(function(){
  "use strict";
  const config=window.DYNAMIX_CONFIG||{};
  const supabase=config.supabaseUrl&&config.supabaseAnonKey&&window.supabase?window.supabase.createClient(config.supabaseUrl,config.supabaseAnonKey):null;
  const games=[["DynaWorld","🌎","DynaStudios"],["Block Battle","⚔️","NovaBrick"],["Speed City","🚗","FastCube"],["Sky Islands","☁️","CloudWorks"],["Obby Trials","🏁","BrickRunner"],["Build Harbor","⚓","MakeWorks"]];
  const catalog=[["Classic Brick","🧱","Free"],["Blue Blox Shirt","👕","25 DynaTix"],["R6 Builder","⚙️","50 DynaTix"],["Hard Hat","⛑️","Free"]];
  function card(item,kind){const [name,icon,meta]=item;return '<a class="card" href="'+(kind==="game"?"games.html":"catalog.html")+'"><div class="thumb">'+icon+'</div><div class="card-body"><strong>'+name+'</strong><span class="muted">'+meta+'</span></div></a>'}
  const pg=document.querySelector("#popularGames"),pc=document.querySelector("#popularCatalog");
  if(pg)pg.innerHTML=games.slice(0,4).map(x=>card(x,"game")).join("");
  if(pc)pc.innerHTML=catalog.map(x=>card(x,"catalog")).join("");
  const toggle=document.querySelector("#sidebarToggle"),sidebar=document.querySelector("#sidebar");
  if(toggle&&sidebar)toggle.addEventListener("click",()=>sidebar.classList.toggle("collapsed"));
  const authStatus=document.querySelector("#authStatus"),authButton=document.querySelector("#authButton");
  async function refreshAuth(){if(!supabase){if(authStatus)authStatus.textContent="Demo mode";return}const {data}=await supabase.auth.getSession();const user=data.session&&data.session.user;if(authStatus)authStatus.textContent=user?(user.email||"Member"):"Guest";if(authButton)authButton.textContent=user?"Log out":"Log in"}
  if(authButton)authButton.addEventListener("click",async()=>{if(!supabase){alert("Configure Supabase in assets/js/config.js.");return}const {data}=await supabase.auth.getSession();if(data.session){await supabase.auth.signOut()}else window.location.href="profile.html";refreshAuth()});
  refreshAuth();window.DynaMix={supabase,games,catalog};
})();
