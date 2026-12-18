#!/usr/bin/env python3
"""Compose store files from this repo's rendered Flutter widget captures.

Requires Pillow with libraqm and the Noto font set (STORE_FONTS can override).
No generated or retouched app UI, and no store service calls.
"""
import argparse
import json
import os
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageOps, ImageFilter

ROOT = Path.cwd()
FONTS = Path(os.getenv('STORE_FONTS', '/usr/share/fonts/truetype/noto'))
CONFIG = {
    'asvabprep': ('#0D192A', '#F5F2E7', '#D8AF56', '#233449', 'NotoSans-Black.ttf', 'NotoKufiArabic-Bold.ttf'),
    'realestateprep': ('#063B2E', '#FFF7E5', '#E4BE68', '#27604D', 'NotoSerif-Bold.ttf', 'NotoSansArabic-Bold.ttf'),
    'ielts': ('#EAF7FF', '#0C3555', '#A33916', '#B9DDF3', 'NotoSans-Bold.ttf', 'NotoSansArabic-Bold.ttf'),
}
DIMS = {'phone': (1080,1920), 'ipad': (2064,2752), 'play7': (1200,1920), 'play10': (1600,2560), 'apple': (1320,2868)}
PLAY = {'en': 'en-US', 'ar': 'ar', 'es': 'es-419', 'tr': 'tr-TR'}
APPLE = {'en': 'en-US', 'ar': 'ar-SA', 'es': 'es-ES', 'tr': 'tr'}


def font(n, f):
    return ImageFont.truetype(str(FONTS/f), max(12,int(n)))


def fit_text(d, value, x, y, width, base, face, color, rtl=False, center=True):
    direction = 'rtl' if rtl else 'ltr'
    n = int(base)
    f = font(n,face)
    while d.textlength(value, font=f, direction=direction) > width:
        n -= 2
        if n < 16:
            raise ValueError(value)
        f = font(n,face)
    d.text((x,y), value, font=f, fill=color, anchor='mm' if center else ('rm' if rtl else 'lm'), direction=direction)


def backdrop(kind, size, cfg):
    w,h=size
    base,_,_,line,*_=cfg
    im=Image.new('RGB',size,base)
    d=ImageDraw.Draw(im)
    if kind == 'asvabprep':
        # Radial contour lines and cut corners from the mission-map language.
        for j in range(10):
            r=w*(.28+j*.13)
            d.ellipse((-r-w*.03,.94*h-r,-w*.03+r,.94*h+r),outline=line,width=max(2,w//540))
        d.polygon([(0,0),(w*.29,0),(0,w*.29)],fill='#1B2A3D')
        d.polygon([(w,h),(w*.74,h),(w,h-w*.26)],fill='#243528')
    elif kind == 'realestateprep':
        # Architectural paper/grid and ghosted arches. No imagery made from stock.
        step=max(23, w//32)
        for x in range(step,w,step):
            d.line((x,0,x,h),fill='#104337',width=max(1,w//900))
        for y in range(step,h,step):
            d.line((0,y,w,y),fill='#104337',width=max(1,w//900))
        for x in [-w*.13, w*.72]:
            d.arc((x,h*.41,x+w*.4,h*.41+w*.4),180,360,fill=line,width=max(3,w//235))
            xa=x+w*.4
            d.line((x,h*.41+w*.2,x,h*.95),fill=line,width=max(3,w//235))
            d.line((xa,h*.41+w*.2,xa,h*.95),fill=line,width=max(3,w//235))
        d.rectangle((w*.035,h*.022,w*.965,h*.978),outline=line,width=max(1,w//480))
    else:
        # Transit map, blue/lake with the app's brick accent as station marks.
        d.ellipse((-w*.30,h*.2,w*.21,h*.2+w*.51),fill='#D9F0FD')
        d.ellipse((w*.72,h*.66,w*1.25,h*.66+w*.53),fill='#D9F0FD')
        d.line((w*.05,h*.90,w*.30,h*.78,w*.70,h*.78,w*.94,h*.61),fill=line,width=max(3,w//170),joint='curve')
        for a,b in [(0.09,.88),(.30,.78),(.70,.78),(.91,.63)]:
            r=w*.012
            d.ellipse((a*w-r,b*h-r,a*w+r,b*h+r),fill='#C44A22',outline='#F4FAFF',width=max(2,w//420))
    return im


def device(im, image, cx, top, cap_w, cap_h, cfg):
    # Keep the capture's aspect ratio and pixels. No cover/crop/retouch.
    display=ImageOps.contain(image.convert('RGB'), (round(cap_w),round(cap_h)), Image.Resampling.LANCZOS)
    dw,dh=display.size
    k=max(6,round(dw*.018))
    left,top=round(cx-dw/2),round(top)
    box=(left-k,top-k,left+dw+k,top+dh+k)
    r=round(min(dw*.043,dh*.040))
    shadow=Image.new('RGBA',im.size)
    sd=ImageDraw.Draw(shadow)
    sd.rounded_rectangle((box[0],box[1]+k,box[2],box[3]+2*k),r+k, fill=(0,0,0,75))
    im.paste((0,0,0),(0,0,*im.size),shadow.getchannel('A').filter(ImageFilter.GaussianBlur(k*1.25)))
    d=ImageDraw.Draw(im)
    d.rounded_rectangle(box,r+k,fill='#142432',outline=cfg[3],width=max(2,k//4))
    # Preserve all four original corners of the Flutter screenshot.
    im.paste(display,(left,top))


def capture(raw,layout,lang,name):
    p=raw/layout/lang/(name+'.png')
    return Image.open(p)


def portrait(kind, cfg, size, in_img, lang, copy, sub, number):
    w,h=size
    im=backdrop(kind,size,cfg)
    d=ImageDraw.Draw(im)
    _,ink,accent,line,face,arabic=cfg
    rtl=lang=='ar'
    face=arabic if rtl else face
    # A compact progress marker, then the one benefit headline.
    fit_text(d, f'{number:02d}',w/2,h*.039,w*.3,h*.022,'NotoSans-Bold.ttf',accent)
    if kind =='asvabprep':
        d.line((w*.38,h*.039,w*.45,h*.039),fill=line,width=max(2,w//240))
        d.line((w*.55,h*.039,w*.62,h*.039),fill=line,width=max(2,w//240))
    fit_text(d,copy,w/2,h*.109,w*.92,min(h*.051,w*.082),face,ink,rtl)
    device(im,in_img,w*.5,h*.171,w*.885,h*.717,cfg)
    d=ImageDraw.Draw(im)
    fit_text(d,sub,w/2,h*.946,w*.87,min(w*.041,h*.023),face,ink,rtl)
    return im


def banner(kind,cfg, size, sample, icon, lang, meta, flavor):
    w,h=size
    im=backdrop(kind,size,cfg)
    d=ImageDraw.Draw(im)
    _,ink,accent,_,face,arabic=cfg
    is_ar=lang=='ar'
    face=arabic if is_ar else face
    c=w*.78 if is_ar else w*.26
    image_x=w*.23 if is_ar else w*.77
    k=round(h*.18)
    ia=ImageOps.fit(icon.convert('RGBA'),(k,k),Image.Resampling.LANCZOS)
    mask=Image.new('L',(k,k)); ImageDraw.Draw(mask).rounded_rectangle((0,0,k,k),int(k*.20),fill=255)
    im.paste(ia,(round(c-k/2),round(h*.155)),mask)
    title,count,disclaimer,heads=meta
    kicker = count if flavor != 'search' else heads[0]
    fit_text(d,title,c,h*.44,w*.43,h*.071,face,ink,is_ar)
    fit_text(d,kicker,c,h*.56,w*.43,h*.062,face,accent,is_ar)
    lines=disclaimer.split(' | ')
    for j,line in enumerate(lines):
        fit_text(d,line,c,h*(.782+j*.049),w*.43,h*.037,face,ink,is_ar)
    device(im,sample,image_x,h*.09,w*.40,h*.82,cfg)
    return im


def write(im,p):
    p.parent.mkdir(parents=True,exist_ok=True)
    im.save(p, 'JPEG', quality=92, subsampling=0, optimize=True)


def main():
    a=argparse.ArgumentParser()
    a.add_argument('--app',choices=list(CONFIG),required=True)
    a.add_argument('--copy',type=Path,default=Path('store/creative.json'))
    a.add_argument('--raw',type=Path,default=Path('build/store-raw'))
    a.add_argument('--out',type=Path,default=Path('store/current-art'))
    opts=a.parse_args()
    cfg=CONFIG[opts.app]
    source=json.loads(opts.copy.read_text())[opts.app]
    icon_path=ROOT/'assets/icon/icon.png'
    icon=Image.open(icon_path)
    for lang,meta in source.items():
        if lang in ('shots', 'tablet_overrides'):
            continue
        title,count,disclaimer,heads=meta
        assert len(heads)==len(source['shots'])==10
        for i,(shot,headline) in enumerate(zip(source['shots'],heads),1):
            phone=capture(opts.raw,'phone',lang,shot)
            sub=title if i != 1 else count
            for layout,folder,store,cap in [
                ('phone','phone','play',8),('play7','tablet7','play',8),('play10','tablet10','play',8),
                ('apple','iphone-6.9','apple',10),('ipad','ipad-13','apple',10),
            ]:
                if i>cap:
                    continue
                loc=(PLAY if store=='play' else APPLE)[lang]
                if layout in ('phone','apple'):
                    app_image, output_headline = phone, headline
                else:
                    tablet_shot, output_headline = source.get('tablet_overrides', {}).get(shot, (shot, headline))
                    app_image = capture(opts.raw,layout,lang,tablet_shot)
                write(portrait(opts.app,cfg,DIMS[layout],app_image,lang,output_headline,sub,i),opts.out/store/loc/folder/f'{i:02d}.jpg')
        home=capture(opts.raw,'phone',lang,source['shots'][0]); focus=capture(opts.raw,'phone',lang,source['shots'][3]);
        write(banner(opts.app,cfg,(1024,500),home,icon,lang,meta,'feature'),opts.out/'play'/PLAY[lang]/'feature-1024x500.jpg')
        write(banner(opts.app,cfg,(3840,1646),home,icon,lang,meta,'header'),opts.out/'apple'/APPLE[lang]/'header-3840x1646.jpg')
        write(banner(opts.app,cfg,(3840,2560),focus,icon,lang,meta,'search'),opts.out/'apple'/APPLE[lang]/'search-3840x2560.jpg')

if __name__=='__main__':
    main()
