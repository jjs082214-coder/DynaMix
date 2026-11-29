(function () {
  "use strict";

  const form = document.querySelector("#creatorUploadForm");
  if (!form) return;

  const fileInput = document.querySelector("#creatorFile");
  const typeInput = document.querySelector("#assetType");
  const status = document.querySelector("#uploadStatus");
  const submit = document.querySelector("#uploadSubmit");

  function setStatus(message, isError) {
    status.textContent = message;
    status.classList.toggle("error-text", Boolean(isError));
  }

  function extensionOf(fileName) {
    return fileName.split(".").pop().toLowerCase();
  }

  function contentTypeFor(extension) {
    const types = {
      dmx: "application/json",
      png: "image/png",
      jpg: "image/jpeg",
      jpeg: "image/jpeg",
      webp: "image/webp",
      glb: "model/gltf-binary"
    };
    return types[extension] || "application/octet-stream";
  }

  async function sha256(file) {
    const bytes = await file.arrayBuffer();
    const hash = await crypto.subtle.digest("SHA-256", bytes);
    return Array.from(new Uint8Array(hash), (byte) => byte.toString(16).padStart(2, "0")).join("");
  }

  function validate(file, assetType) {
    const extension = extensionOf(file.name);
    const isPlace = assetType === "place";
    const allowed = isPlace
      ? ["dmx"]
      : assetType === "clothing"
        ? ["png", "jpg", "jpeg", "webp"]
        : ["png", "jpg", "jpeg", "webp", "glb"];
    const maxBytes = isPlace ? 50 * 1024 * 1024 : 20 * 1024 * 1024;

    if (!allowed.includes(extension)) {
      throw new Error(isPlace
        ? "Place files must use the .dmx extension."
        : "Choose a supported image file" + (assetType === "ugc" ? " or .glb model." : "."));
    }
    if (file.size < 1 || file.size > maxBytes) {
      throw new Error(`File must be between 1 byte and ${isPlace ? "50" : "20"} MB.`);
    }
    return { extension, maxBytes };
  }

  async function uploadPlace(client, user, file, name) {
    let map;
    try {
      map = JSON.parse(await file.text());
    } catch {
      throw new Error("The .dmx file must contain valid JSON.");
    }
    if (!map || map.format !== "dynamix-place" || map.version !== 1 || !Array.isArray(map.bricks)) {
      throw new Error("This is not a supported DynaMix Studio map. Open and save it from DynaMix Studio first.");
    }

    const placeId = crypto.randomUUID();
    const path = `${user.id}/${placeId}.dmx`;
    const hash = await sha256(file);
    const { error: uploadError } = await client.storage
      .from("dmx-places")
      .upload(path, file, { contentType: "application/json", upsert: false });
    if (uploadError) throw uploadError;

    const { error: rowError } = await client.from("places").insert({
      id: placeId,
      owner_id: user.id,
      name,
      visibility: "private",
      dmx_sha256: hash,
      dmx_storage_path: path
    });
    if (rowError) {
      const { error: cleanupError } = await client.storage.from("dmx-places").remove([path]);
      if (cleanupError) {
        throw new Error(`${rowError.message} Uploaded file cleanup also failed: ${cleanupError.message}`);
      }
      throw rowError;
    }
  }

  async function uploadCreatorAsset(client, user, file, name, assetType, extension) {
    const assetId = crypto.randomUUID();
    const path = `${user.id}/${assetType}/${assetId}.${extension}`;
    const mimeType = contentTypeFor(extension);
    const hash = await sha256(file);
    const { error: uploadError } = await client.storage
      .from("creator-assets")
      .upload(path, file, { contentType: mimeType, upsert: false });
    if (uploadError) throw uploadError;

    const { error: rowError } = await client.from("creator_assets").insert({
      id: assetId,
      owner_id: user.id,
      asset_type: assetType,
      name,
      storage_path: path,
      content_type: mimeType,
      byte_size: file.size,
      sha256: hash,
      status: "pending"
    });
    if (rowError) {
      const { error: cleanupError } = await client.storage.from("creator-assets").remove([path]);
      if (cleanupError) {
        throw new Error(`${rowError.message} Uploaded file cleanup also failed: ${cleanupError.message}`);
      }
      throw rowError;
    }
  }

  form.addEventListener("submit", async (event) => {
    event.preventDefault();
    const client = window.DynaMix && window.DynaMix.supabase;
    const file = fileInput.files && fileInput.files[0];
    const assetType = typeInput.value;
    const name = document.querySelector("#assetName").value.trim();

    if (!client) {
      setStatus("Uploads are unavailable until Supabase URL and public anon key are configured.", true);
      return;
    }
    if (!file || !name) {
      setStatus("Enter a name and choose a file.", true);
      return;
    }

    try {
      const { data: { user }, error: authError } = await client.auth.getUser();
      if (authError) throw authError;
      if (!user) throw new Error("Sign in before uploading creator files.");
      const { extension } = validate(file, assetType);

      submit.disabled = true;
      setStatus("Uploading privately…", false);
      if (assetType === "place") {
        await uploadPlace(client, user, file, name);
      } else {
        await uploadCreatorAsset(client, user, file, name, assetType, extension);
      }
      form.reset();
      fileInput.accept = ".dmx";
      setStatus("Saved to your private creator storage. It is not public until publishing and review are implemented.", false);
    } catch (error) {
      setStatus(error.message || "Upload failed.", true);
    } finally {
      submit.disabled = false;
    }
  });

  typeInput.addEventListener("change", () => {
    const accept = {
      place: ".dmx",
      clothing: ".png,.jpg,.jpeg,.webp",
      ugc: ".png,.jpg,.jpeg,.webp,.glb"
    };
    fileInput.accept = accept[typeInput.value];
  });
})();
