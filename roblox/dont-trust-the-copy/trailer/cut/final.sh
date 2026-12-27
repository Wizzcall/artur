# version à mettre en ligne : grain allégé, même son
ffmpeg -y -v error -i $1.mp4 -vf hqdn3d=1.2:1:3:3 -c:v libx264 -preset medium -crf 21.5 -pix_fmt yuv420p -color_primaries bt709 -color_trc bt709 -colorspace bt709 -c:a copy -movflags +faststart $1_web.mp4 && ls -la $1_web.mp4
