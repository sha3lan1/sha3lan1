import { createClient } from "https://esm.sh/@neon/neon-js@latest/supabase";
const cfg=window.ATYAB_CONFIG||{};
try{
  if(!cfg.neonDatabaseUrl)throw new Error("Neon database URL missing.");
  const client=createClient(cfg.neonDatabaseUrl,{auth:{allowAnonymous:true}});
  window.ATYAB_DB=client;
  window.ATYAB_DB_READY=Promise.resolve(client);
  const isAdmin=location.pathname.toLowerCase().endsWith("/admin.html");
  const script=document.createElement("script");
  script.src=isAdmin?"admin.js?v=neon-4":"app.js?v=neon-3";
  script.onerror=()=>{const n=document.getElementById("notice");if(n)n.textContent="تعذر تحميل ملفات المتجر. حدّث الصفحة."};
  document.body.appendChild(script);
}catch(error){
  console.error("Atyab Neon initialization failed:",error);
  const n=document.getElementById("notice")||document.getElementById("productsError");
  if(n){n.textContent="تعذر الاتصال بقاعدة المتجر. حاول تحديث الصفحة.";n.hidden=false}
}
