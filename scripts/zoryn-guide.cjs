/* Generate a standalone, offline reference directly from the Windows command registry. */
const fs = require("node:fs");
const path = require("node:path");
process.chdir(path.resolve(__dirname, ".."));
const read = file => fs.readFileSync(file, "utf8");
const text = {};
for (const line of read("crates/atlas-ui/locales/en.yml").split(/\r?\n/)) {
  const match = line.match(/^([\w.-]+):\s*(.+)$/);
  if (!match) continue;
  let [,key, value] = match;
  if (value.startsWith('"')) {
    try {value = JSON.parse(value)} catch {value=value.replace(/^"|"$/g,"")}
  }
  text[key] = value.split("^")[0].replace(/%\{(\w+)\}/g,"[$1]");
}
const escape = s=>s.replaceAll("&","&amp;").replaceAll("<","&lt;").replaceAll(">","&gt;");
const topics=[
["Home සහ drives","Sidebar එකේ Home තෝරන්න. Ctrl+T ඔබලා අලුත් Home tab එකකුත් විවෘත කරන්න පුළුවන්. This PC යටතේ drive එකක් තෝරලා විවෘත කරන්න. භාවිත කළ ඉඩ, ඉතිරි ඉඩ සහ මුළු ධාරිතාව මෙතැන පෙනෙනවා. USB drive එකක් සම්බන්ධ කළාට පස්සේ Refresh හෝ F5 භාවිත කරන්න. User folder මගින් Windows ගිණුමේ folder එකට යන්න."],
["Tabs සහ panes","Ctrl+T අලුත් tab එකක් විවෘත කරනවා. Ctrl+Shift+T මගින් වසා දැමූ tab එකක් ආපසු ගන්න. Ctrl+Shift+S හෝ Ctrl+Alt+S යොදාගෙන folders දෙකක් එකම window එකේ බලන්න. F6 මගින් pane එක මාරු කරන්න. Session autosave මගින් පරණ layout එක ලබාගන්න පුළුවන්."],
["Search සහ Goto","Ctrl+F මගින් දැන් ඉන්න folder එකේ සොයන්න. Ctrl+Shift+F මගින් subfolders ඇතුළතත් සොයන්න. Ctrl+L මගින් path එකක් ඇතුළු කරන්න. Ctrl+K මගින් නමේ කොටසක් ලියා file එකකට හෝ folder එකකට යන්න. පළමු Goto සෙවුමට index එක සෑදෙන තුරු ටිකක් කල් ගත වෙන්න පුළුවන්."],
["Commands සහ shortcuts","Ctrl+Shift+P ඔබා ක්‍රියාවක නම ලියන්න. Right-click menu එකෙත් අකුරු ලියා commands තෝරන්න පුළුවන්. Ctrl+, ඔබා Settings තුළ shortcuts වෙනස් කරන්න. F1 මගින් පියවරෙන් පියවර භාවිතය පෙන්වන පාඩම් 11 විවෘත කරන්න."],
["Views සහ sorting","Details, List, Grid, Miller columns හෝ Tree තෝරන්න. නම, දිනය, ප්‍රමාණය හෝ වර්ගය අනුව පෙළගස්වන්න. Grouping හා folder-specific views භාවිත කරන්න. Ctrl+B මගින් Branch view බලන්න. Ctrl+. මගින් hidden files පෙන්වන්න."],
["File operations","Copy, cut, paste සහ drag-and-drop භාවිත කරන්න. F2 මගින් නම වෙනස් කරන්න. Files කිහිපයක් සඳහා Batch Rename සොයන්න. එකම නම ඇති විට replace හෝ keep both තෝරාගන්න. Ctrl+Z සහ Ctrl+Shift+Z සහාය දක්වන ක්‍රියාවලට පමණක් යොදන්න. Shift+Delete ස්ථිරව මකා දමන නිසා සැලකිලිමත් වන්න."],
["Quick Look සහ Inspector","File එකක් තෝරා Space ඔබන්න. රූප, PDF, code, text, Office ලිපි සහ media සඳහා preview පහසුකම් ඇත. Ctrl+I මගින් Inspector පෙන්වන්න. සමහර formats සඳහා අමතර codecs හෝ extensions අවශ්‍ය වෙනවා."],
["Bookmarks, Tags සහ Drop Zone","නිතර භාවිත කරන folders bookmark කරන්න. ව්‍යාපෘතියකට අදාළ files එකම tag එකකින් සොයාගන්න. Files කිහිපයක් Drop Zone එකට ඇද තබා destination එකට ගිය පසුව එතැනට ඇද දමන්න."],
["Archives සහ conversion","ZIP, RAR, 7Z, TAR සහ ISO ඇතුළත බලන්න. ZIP සෑදීම සහ extract කිරීම context menu එකෙන් තෝරන්න. Ctrl+Alt+C මගින් conversion විකල්ප බලන්න. සමහර audio, video, document සහ e-book formats සඳහා FFmpeg, Pandoc, LibreOffice හෝ Calibre වැනි අමතර tools අවශ්‍යයි."],
["Disk space සහ cleanup","Drive එකක් තෝරා storage analyzer හරහා විශාල folders treemap එකෙන් හඳුනාගන්න. Cleanup යෝජනා එකින් එක පරීක්ෂා කරන්න. සමහර temporary files Recycle Bin එකට නොගොස් මැකෙනවා. වේගවත් NTFS scan එකට Windows අවසර ඉල්ලිය හැකියි."],
["Network සහ cloud","Network හරහා SMB share එකක් එක් කරන්න. Cloud Drives තුළ Google Drive, OneDrive, SFTP, FTP සහ WebDAV සම්බන්ධතා සකසන්න. Windows තුළ drive එකක් ලෙස mount කිරීමට WinFsp අවශ්‍ය විය හැකියි. Cloud සේවාව අනුව account authorization අවශ්‍යයි."],
["Private folders","Vault මගින් මුරපදයක් යොදා folder එකක් ආරක්ෂා කරන්න. Windows තුළ unlock සහ mount කිරීමට WinFsp අවශ්‍ය වෙනවා. මුලින් පිටපතකින් අත්හදා බලන්න. වැදගත් දත්ත වෙනම backup කර තබන්න."],
["Profiles, themes සහ extensions","Profile මගින් වැඩ සහ පෞද්ගලික settings වෙන් කරන්න. Theme, accent, font, zoom, custom folder icon, Vim mode සහ icon theme සකසන්න. Ctrl+Shift+X මගින් Extensions බලන්න. විශ්වාසදායක extensions පමණක් ස්ථාපනය කරන්න."],
["Performance සහ Windows","Eco mode සක්‍රියයි. Thumbnail cache සීමාව 16 MB. Folder sizes මුලින් අක්‍රියයි. Animations සහ වෙනම indexer එකේ auto-start මුලින් අක්‍රියයි. ඒවා Settings තුළ වෙනස් කළ හැකියි. වෙනම indexer එකට වැඩි RAM අවශ්‍ය වෙන්න පුළුවන්. Win+E හා default folder handler පරිගණකය පුරා බලපාන විකල්ප නිසා Atlas සමග එකවර සක්‍රිය නොකරන්න."],
["Portable data","ZIP එක writable folder එකකට extract කර zoryn.exe ධාවනය කරන්න. portable ගොනුව එතැනම තබන්න. Settings සහ cache සඳහා data folder එක භාවිත වෙනවා. එහි පුද්ගලික තොරතුරු තිබිය හැකියි. වෙනත් අය සමඟ එය බෙදා නොගන්න."],
["Hide සහ Unhide","File එකක් හෝ folder එකක් right-click කර Hide තෝරන්න. හිස් තැනක right-click කර View → Show hidden files තෝරන්න. නැවත පෙනෙන file එක right-click කර Unhide තෝරන්න."],
["VS Code සහ Folder apps","Folder එකක් හෝ එහි හිස් තැනක් right-click කර Open with VS Code තෝරන්න. වෙනත් app එකක් සඳහා Folder apps → Add app… මඟින් folder paths භාරගන්නා විශ්වාසදායක .exe එකක් තෝරන්න. Folder apps → Remove මඟින් ඒ shortcut එක ඉවත් කළ හැකියි."],
["PDF, Word, TXT සහ HTML","Ctrl+Alt+C ඔබලා format එක තෝරන්න. Chrome හෝ Edge මඟින් PDF එකක් හදන විට ලේඛනයේ අකුරු පමණක් ඇතුළත් වෙනවා. පින්තූර සහ මුල් සැකැස්ම ඇතුළත් වෙන්නේ නැහැ. PDF එකක අකුරු හඳුනාගන්න Windows OCR අවශ්‍යයි."],
];
const commands=read("crates/atlas-ui/src/input/commands.rs");
const rows=[];
const ids=new Set();
const alias={"view.quick-look":"quick_look","folder.inherit-view":"folder_inherit","files.paste-shortcut":"paste_shortcut","files.paste-symlink":"paste_symlink"};
for (const [,id,keys] of commands.matchAll(/CommandMeta::remappable\("([^"]+)", (?:Some\("([^"]+)"\)|None)\)/g)){
  const name=alias[id]||id.replace("pane.focus-","pane.").replace(/[.-]/g,"_");
  const k="cmd_"+name;
  ids.add(k);
  const fallback=id.split(".").at(-1).replaceAll("-"," ").replace(/^./,s=>s.toUpperCase());
  rows.push([id.split(".")[0],text[k+"_title"]||fallback,keys?keys.toUpperCase().replaceAll("-","+").replace("++","+-"):"",text[k+"_desc"]||"",id]);
}
const count=rows.length;
for(const [k,v] of Object.entries(text)){
  if(!k.endsWith("_desc")) continue;
  const base = k.slice(0,-5);
  if(base.startsWith("sp_") && text[base] && !/default_fm|win_e|community|winfsp/.test(base)) rows.push(["settings",text[base],"",v,base]);
  if(base.startsWith("cmd_") && !ids.has(base) && text[base+"_title"] && !/license|premium|send_crash_report/.test(base)) rows.push(["more",text[base+"_title"],"",v,base]);
}
const logo=fs.readFileSync("crates/atlas-ui/assets/icons/zoryn.png").toString("base64");
let html = '<!doctype html><html lang="si"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Zoryn · භාවිත මාර්ගෝපදේශය</title><style>'+
'body{background:#10141d;color:#f0f4fe;font:16px/1.85 "Segoe UI","Iskoola Pota",sans-serif;margin:0 auto;padding:3vw;max-width:1040px}header{display:flex;align-items:center;gap:22px}img{width:78px}h1{font-size:34px;line-height:1.2;margin:0}small,a,summary{color:#85deff}summary{cursor:pointer;font-weight:600;padding:10px 0}details{border-bottom:1px solid #2c3444}details p{margin:0 0 16px}nav{display:flex;flex-wrap:wrap;gap:10px;align-items:center;position:sticky;top:0;background:#10141d;padding:12px 0}input,select{padding:11px 16px;font-size:16px;background:#202736;color:white;border:1px solid #46566e;border-radius:10px}input{flex:1;min-width:150px}article{display:grid;grid-template-columns:1fr auto;gap:8px;background:#1b2230;margin:6px 0;padding:12px 16px;border-radius:10px}article[hidden]{display:none}article span{color:#b4c3d9;grid-column:1/-1}kbd{font:13px/1.6 Consolas,monospace;align-self:center;color:#9ee8dc}footer{margin:30px 0;color:#a6b6c8}h2{margin-bottom:0}p{max-width:88ch}</style><header><img alt="" src="data:image/png;base64,'+logo+'"><div><small>WINDOWS x64 &nbsp; / &nbsp; 0.3.1-zoryn.7</small><h1>Zoryn</h1></div></header>'+
'<p>භාවිත මාර්ගෝපදේශය · මාතෘකාවක් තෝරන්න හෝ <a href="#commands">commands සොයන්න</a>.</p>'+
topics.map(([name,desc],i)=>'<details'+(i===0?' open':'')+'><summary>'+name+'</summary><p>'+desc+'</p></details>').join("")+
'<h2 id="commands">Commands &amp; settings</h2><p>'+count+' command bindings සහ අමතර සැකසුම් · පහත දැක්වෙන්නේ default shortcuts. තෝරා ඇති file එක සහ extensions අනුව ලබාගත හැකි commands වෙනස් වෙනවා.</p><nav><input type="search" id="q" aria-label="Search commands" placeholder="Search name, shortcut or action"><select id="group" aria-label="Filter by group"><option value="">All groups</option>'+
Array.from(new Set(rows.map(r=>r[0]))).sort().map(g=>'<option>'+g+'</option>').join("")+'</select><output id="total" aria-live="polite">'+rows.length+'</output></nav>'+
rows.map(([g,n,k,d,id])=>'<article data-group="'+g+'" data-id="'+id+'"><b><small>'+g+' &nbsp; / &nbsp;</small>'+escape(n)+'</b><kbd>'+escape(k)+'</kbd>'+(d?'<span>'+escape(d)+'</span>':'')+'</article>').join("")+
'<footer>Based on Atlas 0.3.1 · AGPL-3.0-or-later · Liquid Glass icons by <a href="https://icons8.com">Icons8</a></footer>'+
'<script>const q=document.querySelector("#q"),group=document.querySelector("#group"),rows=[...document.querySelectorAll("article")];function apply(){let n=0;for(const r of rows){r.hidden=!!((group.value&&r.dataset.group!==group.value)||!(r.textContent+" "+r.dataset.id).toLowerCase().includes(q.value.trim().toLowerCase()));if(!r.hidden)n++}document.querySelector("#total").textContent=n}q.oninput=group.onchange=apply</script></html>';
fs.writeFileSync("docs/Zoryn-Guide.html",html);
console.log({commands:count,rows:rows.length});
