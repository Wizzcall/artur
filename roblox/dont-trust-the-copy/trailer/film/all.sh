cd "$(dirname "$0")"; mkdir -p H V S; rm -f q.*
# file : dossier plan largeur hauteur
for n in o1 o2 o3 x_crawl n4 n2 out c1 c2 c3 cb s0 s1 s8 sb h3 h1 h4 hb n6 g1 g2 g3 n1 n5 n7 n3 r_double r_killer r_detective r_medium r_guard r_ghost w1 w2 x_door t1 t2 t3 t4 x_stand x_ceil x_mirror end end2; do echo "H $n 1920 1080"; done > q.txt
for n in o2 o3 g2 g3 n1 n2 n3 n4 x_crawl w1 x_door r_killer r_medium r_guard x_stand x_ceil x_mirror end; do echo "V $n 1080 1920"; done >> q.txt
for n in t2 t3; do echo "S $n 1080 960"; done >> q.txt
xargs -P 3 -L 1 sh -c '[ -f $0/$1.mp4 ] || node run.js $0 $1 30 $2 $3 >> all.log 2>&1' < q.txt; echo FINI >> all.log
