const fs = require('fs'), vm = require('vm');
const src=fs.readFileSync('reference/kapidakiler-surum-5.html','utf8');
const context=vm.createContext({});
const data=vm.runInContext(src.slice(src.indexOf('const C=['),src.indexOf('// ---- DÜNYA ----'))+'\nJSON.stringify({C,R0,EV,SAY,DAY,NIGHT,DOOR,T,PLACE,CAR,ARM,ROOM,EVT,BUILD,TRAIT,SECRET,CLUE,NAMES,JOBS,GOOD,BAD})',context);
fs.writeFileSync('data/kapidakiler.json',JSON.stringify(JSON.parse(data),null,2)+'\n');
const fig=vm.runInContext(src.slice(src.indexOf('const fig='),src.indexOf('const $=q=>'))+'\nfig',vm.createContext({}));
const art=vm.runInContext(src.slice(src.indexOf('const ART='),src.indexOf('const pine='))+'\n({ART,WALL,LOOK})',vm.createContext({}));
const ZG=vm.runInContext(src.slice(src.indexOf('const ZG='),src.indexOf('const SC='))+'\nZG',vm.createContext({}));
function svg(p,w,h,inside){fs.writeFileSync(p,'<svg xmlns="http://www.w3.org/2000/svg" width="'+w+'" height="'+h+'" viewBox="0 0 '+w+' '+h+'">'+inside+'</svg>\n')}
for (const c of JSON.parse(data).C) svg('assets/characters/'+c.id+'.svg',84,146,fig(c));
svg('assets/characters/zombie.svg',90,146,ZG);
svg('assets/characters/raider.svg',84,146,fig({s:'#c08a64',k:'#3a3a42',hc:'#1b1412',hr:'cap',id:'kemal'})+'<path d="M22 27h36v7H22z" fill="#e5383b"/>');
for (const [id,body] of Object.entries(art.ART)) svg('assets/rooms/'+id+'.svg',92,98,body);
fs.writeFileSync('data/visuals.json',JSON.stringify({WALL:art.WALL,LOOK:art.LOOK},null,2)+'\n');
const vehicle=vm.runInContext(src.slice(src.indexOf('const car=(x,y,k)'),src.indexOf('function sceneBG()'))+'\ncar',vm.createContext({}));
svg('assets/vehicles/kamyonet.svg',115,76,vehicle(5,66,1));
svg('assets/vehicles/minibus.svg',125,80,vehicle(5,70,2));
