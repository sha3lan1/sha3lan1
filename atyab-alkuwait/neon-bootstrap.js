import { createClient } from "https://esm.sh/@neon/neon-js@latest/supabase";
const cfg=window.ATYAB_CONFIG||{};
const url=cfg.neonDatabaseUrl||cfg.supabaseUrl;
if(!url){console.error("Neon database URL missing");}
else{
  const client=createClient(url,{auth:{allowAnonymous:true}});
  client.storage={from:()=>({
    async upload(path,file){
      try{
        const data=await new Promise((resolve,reject)=>{
          const img=new Image(),reader=new FileReader();
          reader.onload=()=>{img.onload=()=>{const max=1200,scale=Math.min(max/img.width,max/img.height,1),c=document.createElement("canvas");c.width=Math.max(1,Math.round(img.width*scale));c.height=Math.max(1,Math.round(img.height*scale));c.getContext("2d").drawImage(img,0,0,c.width,c.height);resolve(c.toDataURL("image/jpeg",.78));};img.onerror=reject;img.src=reader.result;};
          reader.onerror=reject;reader.readAsDataURL(file);
        });
        localStorage.setItem("atyab-image:"+path,data);
        return {data:{path},error:null};
      }catch(error){return {data:null,error};}
    },
    getPublicUrl(path){return {data:{publicUrl:localStorage.getItem("atyab-image:"+path)||""}}}
  })};
  window.supabase={createClient:()=>client};
  const script=document.createElement("script");
  script.src=location.pathname.endsWith("admin.html")?"admin.js?v=neon-2":"app.js?v=neon-2";
  document.body.appendChild(script);
}