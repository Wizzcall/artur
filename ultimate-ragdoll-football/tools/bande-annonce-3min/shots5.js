/* les sept stades : un plan d'ensemble, un plan de détail */
const orb=(env,c,a0,a1,r0,r1,h0,h1,l0,l1,fov,x={},roll=[.05,0])=>({env,f(t){const u=ss(-.6,3.4,t),a=mix(a0,a1,u);if(x.fx)x.fx(t,u);camera([c[0]+Math.cos(a)*mix(r0,r1,u),mix(h0,h1,u),c[1]+Math.sin(a)*mix(r0,r1,u)*.82],l0.map((q,i)=>mix(q,l1[i],u)),fov,mix(roll[0],roll[1],u));return{F:[0,3,0],cheer:1.6,exp:1.06,...x}}});
const trav=(env,p0,p1,l0,l1,fov,x={},roll=[0,0])=>({env,f(t){const u=ss(-.6,3.4,t);if(x.fx)x.fx(t,u);camera(p0.map((q,i)=>mix(q,p1[i],u)),l0.map((q,i)=>mix(q,l1[i],u)),fov,mix(roll[0],roll[1],u));return{F:[0,3,0],cheer:1.6,exp:1.06,...x}}});
Object.assign(SH,{
 stN1:orb('Nova',[0,0],-2.25,-1.75,215,185,96,74,[0,30,0],[0,34,0],58,{E:SOIR,bloom:.8}),
 stN2:trav('Nova',[-92,9,-34],[-62,12,-20],[24,52,16],[16,58,10],64,{E:SOIR,bloom:.8,cheer:2},[-.08,.02]),
 stC1:orb('Cauldron',[0,0],-2.62,-2.36,250,215,168,150,[0,20,0],[0,16,0],50),
 stC2:trav('Cauldron',[62,26,38],[88,44,58],[140,52,104],[148,66,108],52,{cheer:2}),
 stV1:orb('Volcano',[0,0],2.5,2.1,235,195,120,84,[0,22,0],[0,26,-10],54,{bloom:.75,exp:1.2,fx:t=>embers(V(-20,20,20),t,320,[260,100,220],'#ff6a1e',.8)}),
 stV2:trav('Volcano',[-6,34,70],[2,44,92],[16,84,203],[13,96,203],58,{bloom:.75,exp:1.2,cheer:2,fx:t=>embers(V(10,60,170),t,420,[120,80,50],'#ff6a1e',.55)}),
 stR1:orb('Coliseum',[0,0],-2.7,-2.25,232,196,126,96,[0,26,0],[0,24,0],54),
 stR2:trav('Coliseum',[70,7,52],[78,10,60],[128,20,76],[130,24,80],58,{cheer:2}),
 stP1:orb('Crown',[0,0],-2.05,-1.6,150,120,40,60,[0,62,60],[0,70,60],66,{bloom:.75,exp:1.2,fx:t=>embers(V(0,10,0),t,260,[220,110,160],'#ffce62',.6)}),
 stP2:trav('Crown',[82,10,44],[90,14,46],[138,16,40],[140,18,42],56,{bloom:.6,exp:1.1,cheer:2,fx:t=>{embers(V(128,2,56),t,200,[50,50,50],'#ffce62',.2)}}),
 stA1:trav('Academy',[-250,96,-70],[-215,74,-50],[40,0,10],[60,2,10],52,{cheer:.8}),
 stA2:trav('Academy',[70,16,-86],[96,20,-66],[190,22,6],[190,26,6],54,{cheer:.8}),
 stT1:orb('Skyline',[0,0],-2.62,-2.25,285,250,112,126,[0,-40,0],[0,-6,0],56,{exp:1.8,wall:1.4,bloom:.85,amb:1.5}),
 stT2:({env:'Skyline',f(t){const u=ss(-.6,3.4,t);act('hero',{at:[14,0,10],face:PX-.5,pose:{armL:[.1,0,-.35],armR:[.1,0,.35],legL:[0,0,-.12],legR:[0,0,.12]}});putBall(V(17,G+BR,11.6),[0,0,0]);camera([mix(-4,1,u),mix(3,4.4,u),mix(-3,1,u)],[mix(20,18,u),4.2,mix(2,3,u)],62,mix(.05,0,u));return{F:[14,3,10],cheer:1,exp:1.5,wall:1.4,bloom:.85,amb:1.2}}}),
 c7:carte('Crown',-2.4,-2.05,205,160,120,66,{},{bloom:.7,exp:1.15})});
