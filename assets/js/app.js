(function () {
  "use strict";

  const config = window.DYNAMIX_CONFIG || {};
  const supabase = config.supabaseUrl && config.supabaseAnonKey && window.supabase
    ? window.supabase.createClient(config.supabaseUrl, config.supabaseAnonKey)
    : null;
  const games = [
    {
      name: "DynaWorld",
      status: "First world · awaiting its .dmx map",
      image: "assets/images/preview-placeholder.png",
      href: "games.html"
    }
  ];

  function renderGames(container) {
    if (!container) return;
    container.innerHTML = games.map((game) =>
      `<a class="card" href="${game.href}">
        <div class="thumb"><img src="${game.image}" alt="DynaWorld preview art"></div>
        <div class="card-body"><strong>${game.name}</strong><span class="muted">${game.status}</span></div>
      </a>`
    ).join("");
  }

  function renderCatalogEmpty(container) {
    if (!container) return;
    container.innerHTML = '<p class="empty-state">No catalog items have been published yet.</p>';
  }

  renderGames(document.querySelector("#popularGames"));
  renderCatalogEmpty(document.querySelector("#popularCatalog"));

  const toggle = document.querySelector("#sidebarToggle");
  const sidebar = document.querySelector("#sidebar");
  if (toggle && sidebar) {
    toggle.addEventListener("click", () => sidebar.classList.toggle("collapsed"));
  }

  const authStatus = document.querySelector("#authStatus");
  const authButton = document.querySelector("#authButton");
  async function refreshAuth() {
    if (!supabase) {
      if (authStatus) authStatus.textContent = "Account setup required";
      return;
    }

    const { data, error } = await supabase.auth.getSession();
    if (error) {
      if (authStatus) authStatus.textContent = "Account service unavailable";
      return;
    }
    const user = data.session && data.session.user;
    if (authStatus) authStatus.textContent = user ? (user.email || "Member") : "Guest";
    if (authButton) authButton.textContent = user ? "Log out" : "Log in";
  }

  if (authButton) {
    authButton.addEventListener("click", async () => {
      if (!supabase) {
        if (authStatus) authStatus.textContent = "Add Supabase settings in assets/js/config.js to enable accounts.";
        return;
      }

      const { data, error } = await supabase.auth.getSession();
      if (error) {
        if (authStatus) authStatus.textContent = error.message;
        return;
      }
      if (data.session) {
        const { error: signOutError } = await supabase.auth.signOut();
        if (signOutError && authStatus) authStatus.textContent = signOutError.message;
      } else {
        window.location.href = "profile.html";
      }
      await refreshAuth();
    });
  }

  refreshAuth();
  window.DynaMix = { supabase, games };
})();
