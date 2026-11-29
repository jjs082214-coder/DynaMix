(function () {
  "use strict";

  const canvas = document.querySelector("#studioCanvas");
  if (!canvas) return;

  const context = canvas.getContext("2d");
  const cellSize = 32;
  const placeName = document.querySelector("#placeName");
  const colorInput = document.querySelector("#brickColor");
  const sizeInput = document.querySelector("#brickSize");
  const status = document.querySelector("#studioStatus");
  const deleteButton = document.querySelector("#deleteBrick");
  const fileInput = document.querySelector("#mapFile");
  let bricks = [];
  let selectedId = null;
  let tool = "place";

  function setStatus(message, isError) {
    status.textContent = message;
    status.classList.toggle("error-text", Boolean(isError));
  }

  function dimensionsFromControl() {
    return sizeInput.value.split(",").map(Number);
  }

  function drawGrid() {
    context.clearRect(0, 0, canvas.width, canvas.height);
    context.fillStyle = "#f8fbff";
    context.fillRect(0, 0, canvas.width, canvas.height);

    context.strokeStyle = "#e0e8f1";
    context.lineWidth = 1;
    for (let x = canvas.width / 2 % cellSize; x < canvas.width; x += cellSize) {
      context.beginPath();
      context.moveTo(x, 0);
      context.lineTo(x, canvas.height);
      context.stroke();
    }
    for (let y = canvas.height / 2 % cellSize; y < canvas.height; y += cellSize) {
      context.beginPath();
      context.moveTo(0, y);
      context.lineTo(canvas.width, y);
      context.stroke();
    }
    context.strokeStyle = "#6985a5";
    context.lineWidth = 2;
    context.beginPath();
    context.moveTo(canvas.width / 2, 0);
    context.lineTo(canvas.width / 2, canvas.height);
    context.moveTo(0, canvas.height / 2);
    context.lineTo(canvas.width, canvas.height / 2);
    context.stroke();
  }

  function brickBounds(brick) {
    const width = brick.size[0] * cellSize;
    const depth = brick.size[2] * cellSize;
    return {
      x: canvas.width / 2 + brick.position[0] * cellSize - width / 2,
      y: canvas.height / 2 + brick.position[2] * cellSize - depth / 2,
      width,
      height: depth
    };
  }

  function drawBrick(brick) {
    const bounds = brickBounds(brick);
    context.fillStyle = brick.color;
    context.fillRect(bounds.x, bounds.y, bounds.width, bounds.height);
    context.strokeStyle = brick.id === selectedId ? "#e28b20" : "#334d69";
    context.lineWidth = brick.id === selectedId ? 3 : 1;
    context.strokeRect(bounds.x, bounds.y, bounds.width, bounds.height);

    context.fillStyle = "rgba(255,255,255,.45)";
    for (let x = bounds.x + cellSize / 2; x < bounds.x + bounds.width; x += cellSize) {
      for (let y = bounds.y + cellSize / 2; y < bounds.y + bounds.height; y += cellSize) {
        context.beginPath();
        context.arc(x, y, 3, 0, Math.PI * 2);
        context.fill();
      }
    }
  }

  function render() {
    drawGrid();
    bricks.forEach(drawBrick);
    deleteButton.disabled = selectedId === null;
  }

  function pointerPosition(event) {
    const bounds = canvas.getBoundingClientRect();
    return {
      x: (event.clientX - bounds.left) * canvas.width / bounds.width,
      y: (event.clientY - bounds.top) * canvas.height / bounds.height
    };
  }

  function brickAt(point) {
    for (let index = bricks.length - 1; index >= 0; index -= 1) {
      const bounds = brickBounds(bricks[index]);
      if (point.x >= bounds.x && point.x <= bounds.x + bounds.width &&
          point.y >= bounds.y && point.y <= bounds.y + bounds.height) {
        return bricks[index];
      }
    }
    return null;
  }

  function createMap() {
    return {
      format: "dynamix-place",
      version: 1,
      name: placeName.value.trim() || "New Place",
      settings: { gridSize: 1, spawn: [0, 1, 0] },
      bricks,
      scripts: []
    };
  }

  function validMap(map) {
    return map && map.format === "dynamix-place" && map.version === 1 &&
      Array.isArray(map.bricks) && map.bricks.length <= 50000 &&
      map.bricks.every((brick) =>
        brick && Array.isArray(brick.position) && brick.position.length === 3 &&
        Array.isArray(brick.size) && brick.size.length === 3 &&
        typeof brick.color === "string" && /^#[0-9a-f]{6}$/i.test(brick.color)
      );
  }

  canvas.addEventListener("click", (event) => {
    const point = pointerPosition(event);
    if (tool === "select") {
      const brick = brickAt(point);
      selectedId = brick ? brick.id : null;
      render();
      return;
    }

    const positionX = Math.round((point.x - canvas.width / 2) / cellSize);
    const positionZ = Math.round((point.y - canvas.height / 2) / cellSize);
    const [width, depth] = dimensionsFromControl();
    const brick = {
      id: crypto.randomUUID(),
      position: [positionX, 0, positionZ],
      size: [width, 1, depth],
      color: colorInput.value.toLowerCase(),
      surface: "studs",
      physics: { anchored: true, canCollide: true }
    };
    bricks.push(brick);
    selectedId = brick.id;
    render();
    setStatus(`${bricks.length} brick${bricks.length === 1 ? "" : "s"} in this place.`, false);
  });

  document.querySelector("#placeTool").addEventListener("click", (event) => {
    tool = "place";
    event.currentTarget.setAttribute("aria-pressed", "true");
    document.querySelector("#selectTool").setAttribute("aria-pressed", "false");
  });
  document.querySelector("#selectTool").addEventListener("click", (event) => {
    tool = "select";
    event.currentTarget.setAttribute("aria-pressed", "true");
    document.querySelector("#placeTool").setAttribute("aria-pressed", "false");
  });
  deleteButton.addEventListener("click", () => {
    bricks = bricks.filter((brick) => brick.id !== selectedId);
    selectedId = null;
    render();
    setStatus(`${bricks.length} brick${bricks.length === 1 ? "" : "s"} in this place.`, false);
  });
  document.querySelector("#clearMap").addEventListener("click", () => {
    bricks = [];
    selectedId = null;
    render();
    setStatus("The map is empty.", false);
  });
  document.querySelector("#downloadMap").addEventListener("click", () => {
    const name = (placeName.value.trim() || "New Place").replace(/[<>:"/\\|?*\x00-\x1f]/g, "-");
    const blob = new Blob([JSON.stringify(createMap())], { type: "application/json" });
    const url = URL.createObjectURL(blob);
    const link = document.createElement("a");
    link.href = url;
    link.download = `${name}.dmx`;
    link.click();
    setTimeout(() => URL.revokeObjectURL(url), 1000);
    setStatus(`Downloaded ${name}.dmx. Upload it from Develop → Creator uploads.`, false);
  });
  document.querySelector("#openMap").addEventListener("click", () => fileInput.click());
  fileInput.addEventListener("change", async () => {
    const file = fileInput.files && fileInput.files[0];
    if (!file) return;
    try {
      const map = JSON.parse(await file.text());
      if (!validMap(map)) throw new Error("This is not a supported DynaMix Studio .dmx map.");
      bricks = map.bricks;
      placeName.value = map.name || "New Place";
      selectedId = null;
      render();
      setStatus(`Opened ${file.name} with ${bricks.length} bricks.`, false);
    } catch (error) {
      setStatus(error.message || "Could not open this map.", true);
    } finally {
      fileInput.value = "";
    }
  });

  render();
})();
