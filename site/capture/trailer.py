# Monta o vídeo da página com as cenas gravadas por scenes.gd e atualiza os botões de cada parte.
#   python3 site/capture/trailer.py <pasta das cenas .avi>
# A música é uma das do dono do jogo (livres), baixa e abaixando sozinha quando um som do jogo toca.
# Precisa do ffmpeg e do fonttools (para tirar o negrito da Montserrat). Os tempos de cada corte são em segundos.
import os,re,sys
ROOT=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
os.chdir(sys.argv[1])
import subprocess
segs=[("Saída","quebra",5.7,9.4),("Caçapa Gigante","gigante",5.3,7.0),(None,"gigante",8.7,12.0),("Meteoro","meteoro",5.4,7.0),(None,"meteoro",8.9,11.9),
("Corte do Samurai","corte",5.7,7.4),(None,"corte",9.3,12.5),("Bola Torta","torta",6.2,11.2),("Volta dos Mortos","zumbis",5.4,8.4),("Chuva de Brancas","chuva",5.4,6.8),(None,"chuva",9.0,12.0),("Dupla","dupla",4.7,6.5),(None,"dupla",10.3,12.4)]
SONG=("rack_and_rhythm",10.0) # qual música e de que segundo ela começa
F="bold.ttf"
subprocess.run(["fonttools","varLib.instancer","-q",ROOT+"/assets/fonts/Montserrat.ttf","wght=800","-o",F],check=True)
L={c:float(subprocess.check_output(["ffprobe","-v","error","-select_streams","v","-show_entries","stream=duration","-of","csv=p=0",c+".avi"])) for c in {s[1] for s in segs}}
for s in segs:
    if s[3]>L[s[1]]: print("curto",s,L[s[1]])
segs=[(n,c,a,min(b,L[c])) for n,c,a,b in segs]
cmd=["ffmpeg","-v","error","-y"];fc="";t=0;ch=[]
for i,(n,c,a,b) in enumerate(segs):
    cmd+=["-ss",str(a),"-t",str(round(b-a,3)),"-i",c+".avi"]; d=b-a
    fc+=f"[{i}:v]fps=30,format=yuv420p,setsar=1,setpts=PTS-STARTPTS[v{i}];[{i}:a]afade=t=in:d=0.05,afade=t=out:st={d-.12:.3f}:d=0.12,asetpts=PTS-STARTPTS[a{i}];"
    if n: ch.append((round(t+.05,2),n))
    t+=d
n=len(segs); E=3.0
cmd+=["-ss","9","-t","3","-i","heroi.avi","-loop","1","-t","3","-i",ROOT+"/assets/ui/logo.png","-ss",str(SONG[1]),"-t",str(t+E),"-i",f"{ROOT}/assets/audio/music/songs/{SONG[0]}.ogg"]
fc+=f"[{n}:v]fps=30,boxblur=8,eq=brightness=-0.16,setsar=1,setpts=PTS-STARTPTS[bg];[{n+1}:v]scale=560:-1,fps=30[lg];[bg][lg]overlay=(W-w)/2:70:shortest=1,drawtext=fontfile={F}:text='Jogue de graça no navegador ou no Android':fontsize=36:fontcolor=white:x=(w-tw)/2:y=560,format=yuv420p,fade=t=in:d=0.3,setsar=1[v{n}];[{n}:a]afade=t=out:st=2.4:d=0.6[a{n}];"
fc+="".join(f"[v{i}][a{i}]" for i in range(n+1))+f"concat=n={n+1}:v=1:a=1[v][sfx];[sfx]loudnorm=I=-18:TP=-2,aresample=48000,asplit[game][key];"
fc+=f"[{n+2}:a]loudnorm=I=-22:TP=-3,aresample=48000,aformat=channel_layouts=stereo,afade=t=in:d=0.4,afade=t=out:st={t+E-2:.2f}:d=2[song];[song][key]sidechaincompress=threshold=0.06:ratio=3:attack=15:release=350[bed];"
fc+="[game][bed]amix=inputs=2:duration=first:normalize=0,alimiter=limit=0.8:level=0[a]"
cmd+=["-filter_complex",fc,"-map","[v]","-map","[a]","-c:v","libx264","-preset","medium","-crf","24","-c:a","aac","-b:a","128k","-ar","48000","-movflags","+faststart",ROOT+"/site/page/media/trailer.mp4"]
subprocess.run(cmd,check=True); print(t+E)
h="".join(f'<button type="button" data-at="{a}"><time>{int(a)//60}:{int(a)%60:02d}</time>{n}</button>' for a,n in ch)
p=ROOT+"/site/page/index.html"; s=open(p).read()
s=re.sub(r'(aria-label="Pular para uma parte do vídeo">).*?</div>',lambda m:m[1]+h+"</div>",s); open(p,"w").write(s)
