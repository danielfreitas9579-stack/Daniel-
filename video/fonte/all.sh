cd "$(dirname "$0")"; for k in 0 1 2 3; do node render.js $k & done; wait
printf "file seg%d.mp4\n" 0 1 2 3 > l.txt
ffmpeg -v error -y -f concat -i l.txt -i ../tts/mix_n.wav -t 44.5 -c:v libx264 -preset medium -crf 18 -maxrate 14M -bufsize 20M -profile:v high -pix_fmt yuv420p -colorspace bt709 -color_primaries bt709 -color_trc bt709 -g 60 -c:a aac -b:a 256k -ar 48000 -movflags +faststart nexo-design-anuncio.mp4
ffprobe -v error -show_entries stream=codec_name,width,height,r_frame_rate,nb_frames,duration,pix_fmt -show_entries format=duration,size -of compact nexo-design-anuncio.mp4
