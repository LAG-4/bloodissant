import json,sys
S=sys.argv[1]; tool=sys.argv[2]; f=sys.argv[3]; extra=json.loads(sys.argv[4]) if len(sys.argv)>4 else {}
pic=dict(quality=.72,maxDimension=1600,format="jpeg",stripMetadata=True,resizeMode=dict(kind="maxDimension",maxDimension=1600,width=1600,height=1200,exactMode="stretch"),watermark=dict(kind="off",text="",logoPath="",position="bottomRight",opacity=.45,margin=32,scale=.18),renamePattern=dict(rawValue=""),background="transparent",preserveModificationDate=False)
for k,v in extra.pop("pic",{}).items():
    if isinstance(v,dict): pic[k].update(v)
    else: pic[k]=v
o=dict(tool=tool,path=f"{S}/in/{f}",folder=f"{S}/ours",picture=pic); o.update(extra)
print("media|make|0|0|"+json.dumps(o,ensure_ascii=False))
