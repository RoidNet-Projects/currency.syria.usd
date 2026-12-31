#!/usr/bin/env python3
"""currency.syria.usd ASC: create version / submit / verify.
Guarded to bundle com.roidnet.currency.syria.usd, version 1.0.1,
releaseType AFTER_APPROVAL always. Env: ASC_KEY_P8."""
import os,sys,json,time,base64,urllib.request,urllib.error
import jwt
BUNDLE="com.roidnet.currency.syria.usd"; VERSION="1.0.1"; BUILD="4"
key=os.environ["ASC_KEY_P8"].strip()
if "BEGIN" not in key:
    try: key=base64.b64decode(key).decode()
    except Exception: key=key.replace("\\n","\n")
def tok():
    now=int(time.time())
    return jwt.encode({"iss":"b2ce6a35-e81a-49bf-8d70-71266b8ae739","iat":now,"exp":now+900,"aud":"appstoreconnect-v1"},key,algorithm="ES256",headers={"kid":"XNCL6YSP92","typ":"JWT"})
def call(method,path,body=None):
    r=urllib.request.Request("https://api.appstoreconnect.apple.com"+path,data=json.dumps(body).encode() if body is not None else None,method=method,headers={"Authorization":"Bearer "+tok(),"Content-Type":"application/json"})
    try:
        with urllib.request.urlopen(r,timeout=90) as x:
            raw=x.read(); d=json.loads(raw) if raw else {}
            print(method,path,"->",x.status,flush=True); return x.status,d
    except urllib.error.HTTPError as e:
        raw=e.read().decode('utf-8','replace'); print(method,path,"->",e.code,raw[:700],flush=True)
        try:return e.code,json.loads(raw)
        except:return e.code,{"raw":raw[:700]}
def app_id():
    s,d=call("GET",f"/v1/apps?filter[bundleId]={BUNDLE}&limit=5")
    assert s==200 and d.get("data"), d
    return d["data"][0]["id"]
def find_version(aid):
    s,d=call("GET",f"/v1/apps/{aid}/appStoreVersions?filter[platform]=IOS&limit=50")
    for v in d.get("data",[]):
        print("VERSION_SEEN",v["attributes"].get("versionString"),v["attributes"].get("appStoreState"),v["attributes"].get("releaseType"))
        if v["attributes"].get("versionString")==VERSION: return v
    return None
def create_version():
    aid=app_id(); v=find_version(aid)
    if v:
        print("version exists",v["id"],v["attributes"]); 
        if v["attributes"].get("releaseType")!="AFTER_APPROVAL":
            call("PATCH",f"/v1/appStoreVersions/{v['id']}",{"data":{"type":"appStoreVersions","id":v["id"],"attributes":{"releaseType":"AFTER_APPROVAL"}}})
        return aid,v
    s,d=call("POST","/v1/appStoreVersions",{"data":{"type":"appStoreVersions","attributes":{"platform":"IOS","versionString":VERSION,"releaseType":"AFTER_APPROVAL","copyright":"© 2026 RoidNet"},"relationships":{"app":{"data":{"type":"apps","id":aid}}}}})
    assert s in (200,201), d
    print("created version",d["data"]["id"],d["data"]["attributes"])
    return aid,d["data"]
NOTES="""Syrian Lira to USD Exchange shows live Syrian pound exchange rates against the US dollar and other currencies, gold prices by karat, and a currency calculator. No account or login is needed; all rates and the calculator are free.

Ads: banner, native in the rates list, interstitial at natural breaks (tab change, closing the calculator), app-open on return from background, and an optional rewarded video on the home screen that hides ads for 24 hours. Ads are non-personalized; the app does not request App Tracking Transparency.

Subscriptions: currency.syria.usd.mo (monthly) and currency.syria.usd.yr (yearly) remove all ads. Restore Purchases is on the Premium screen. Buying is not required to use any rate or calculator feature.

External services: exchange-rate API for prices, AdMob (with Unity mediation) for ads, Firebase Analytics/Crashlytics. Prices can differ by city (Damascus / Al-Hasakah tabs) because the Syrian market rate differs by region; the app is consistent worldwide otherwise."""
WHATS_NEW={"en-US":"- Faster, lighter ads: ads now load only when needed\n- Watch a video to hide ads for 24 hours\n- Stability and performance fixes",
"ar-SA":"- إعلانات أخف وأسرع: تُحمَّل فقط عند الحاجة\n- شاهد فيديو واخفِ الإعلانات 24 ساعة\n- إصلاحات للاستقرار والأداء"}
def submit():
    aid,v=create_version(); vid=v["id"]
    # attach build 4 if not attached
    s,d=call("GET",f"/v1/appStoreVersions/{vid}/build")
    cur=(d.get("data") or {}).get("id")
    print("attached build",cur,(d.get("data") or {}).get("attributes"))
    if not cur:
        s,d=call("GET",f"/v1/builds?filter[app]={aid}&limit=20&sort=-uploadedDate")
        build=None
        for b in d.get("data",[]):
            if b["attributes"].get("version")==BUILD and b["attributes"].get("processingState")=="VALID": build=b;break
        assert build, "VALID build 4 not found"
        s,d=call("PATCH",f"/v1/appStoreVersions/{vid}/relationships/build",{"data":{"type":"builds","id":build["id"]}})
        assert s in (200,204), d
    # localizations whatsNew (copy structure from existing version locs if needed)
    s,d=call("GET",f"/v1/appStoreVersions/{vid}/appStoreVersionLocalizations?limit=20")
    locs=d.get("data",[]); print("locs",[(l["attributes"].get("locale")) for l in locs])
    if not locs:
        # clone locales from previous version
        s2,d2=call("GET",f"/v1/apps/{aid}/appStoreVersions?filter[platform]=IOS&limit=50")
        for ov in d2.get("data",[]):
            if ov["id"]==vid: continue
            s3,d3=call("GET",f"/v1/appStoreVersions/{ov['id']}/appStoreVersionLocalizations?limit=20")
            for l in d3.get("data",[]):
                a=dict(l["attributes"]); a["whatsNew"]=WHATS_NEW.get(a.get("locale"),WHATS_NEW["en-US"])
                s4,d4=call("POST","/v1/appStoreVersionLocalizations",{"data":{"type":"appStoreVersionLocalizations","attributes":a,"relationships":{"appStoreVersion":{"data":{"type":"appStoreVersions","id":vid}}}}})
                print("clone loc",a.get("locale"),s4)
            break
        s,d=call("GET",f"/v1/appStoreVersions/{vid}/appStoreVersionLocalizations?limit=20"); locs=d.get("data",[])
    for l in locs:
        loc=l["attributes"].get("locale")
        wn=WHATS_NEW.get(loc,WHATS_NEW["en-US"])
        if l["attributes"].get("whatsNew")!=wn:
            call("PATCH",f"/v1/appStoreVersionLocalizations/{l['id']}",{"data":{"type":"appStoreVersionLocalizations","id":l["id"],"attributes":{"whatsNew":wn}}})
    # review detail notes + contact phone
    s,d=call("GET",f"/v1/appStoreVersions/{vid}/appStoreReviewDetail")
    rd=d.get("data")
    if rd:
        attrs={"notes":NOTES,"contactPhone":"+905510185488","contactEmail":"info@roidnet.com","contactFirstName":"Muhammad","contactLastName":"RoidNet","demoAccountRequired":False}
        call("PATCH",f"/v1/appStoreReviewDetails/{rd['id']}",{"data":{"type":"appStoreReviewDetails","id":rd["id"],"attributes":attrs}})
    else:
        attrs={"notes":NOTES,"contactPhone":"+905510185488","contactEmail":"info@roidnet.com","contactFirstName":"Muhammad","contactLastName":"RoidNet","demoAccountRequired":False}
        call("POST","/v1/appStoreReviewDetails",{"data":{"type":"appStoreReviewDetails","attributes":attrs,"relationships":{"appStoreVersion":{"data":{"type":"appStoreVersions","id":vid}}}}})
    # ensure AFTER_APPROVAL
    call("PATCH",f"/v1/appStoreVersions/{vid}",{"data":{"type":"appStoreVersions","id":vid,"attributes":{"releaseType":"AFTER_APPROVAL"}}})
    # age rating: find declaration via appInfo (new ASC model)
    ard_id=None
    s,d=call("GET",f"/v1/apps/{aid}/appInfos?limit=10")
    print("APP_INFOS",[(x["id"],x["attributes"].get("appStoreState"),x["attributes"].get("state")) for x in d.get("data",[])])
    for info in d.get("data",[]):
        s2,d2=call("GET",f"/v1/appInfos/{info['id']}/ageRatingDeclaration")
        print("APPINFO_ARD",info["id"],s2,d2.get("data"))
        if d2.get("data"): ard_id=d2["data"]["id"]; break
    if not ard_id:
        s,d=call("GET",f"/v1/appStoreVersions/{vid}?include=ageRatingDeclaration")
        print("VERSION_INCLUDE_ARD",s,d.get("included"))
        for inc in d.get("included",[]):
            if inc.get("type")=="ageRatingDeclarations": ard_id=inc["id"]
    print("ARD_ID",ard_id)
    attrs={"alcoholTobaccoOrDrugUseOrReferences":"NONE","contests":"NONE",
    "gamblingSimulated":"NONE","horrorOrFearThemes":"NONE",
    "matureOrSuggestiveThemes":"NONE","medicalOrTreatmentInformation":"NONE",
    "profanityOrCrudeHumor":"NONE","sexualContentGraphicAndNudity":"NONE",
    "sexualContentOrNudity":"NONE","violenceCartoonOrFantasy":"NONE",
    "violenceRealistic":"NONE","violenceRealisticProlongedGraphicOrSadistic":"NONE",
    "unrestrictedWebAccess":False,"gambling":False,"lootBox":False,
    "messagingAndChat":False,"parentalControls":False,"ageAssurance":False,
    "socialMedia":False,"socialMediaAgeRestricted":False,
    "userGeneratedContent":False,"advertising":False,
    "healthOrWellnessTopics":False,"ageRatingOverride":"NONE"}
    if ard_id:
        for attempt in range(12):
            s,d=call("PATCH",f"/v1/ageRatingDeclarations/{ard_id}",{"data":{"type":"ageRatingDeclarations","id":ard_id,"attributes":attrs}})
            print("AGE_RATING_PATCH",attempt,s)
            if s in (200,201,204): break
            txt=json.dumps(d); dropped=False
            for k in list(attrs):
                if f"/data/attributes/{k}" in txt:
                    print("AGE_RATING_DROP",k); del attrs[k]; dropped=True
            if not dropped:
                print("AGE_RATING_PATCH_FAILED",txt[:1500]); break
    # reuse an existing READY_FOR_REVIEW submission if present
    sub=None
    s0,d0=call("GET",f"/v1/reviewSubmissions?filter[app]={aid}&filter[platform]=IOS&limit=10")
    for x in d0.get("data",[]):
        if x["attributes"].get("state")=="READY_FOR_REVIEW": sub=x["id"]; print("reuse submission",sub); break
    if not sub:
        s,d=call("POST","/v1/reviewSubmissions",{"data":{"type":"reviewSubmissions","attributes":{"platform":"IOS"},"relationships":{"app":{"data":{"type":"apps","id":aid}}}}})
        if s in (200,201): sub=d["data"]["id"]; print("submission",sub,d["data"]["attributes"])
    if sub:
        s,d=call("POST","/v1/reviewSubmissionItems",{"data":{"type":"reviewSubmissionItems","relationships":{"reviewSubmission":{"data":{"type":"reviewSubmissions","id":sub}},"appStoreVersion":{"data":{"type":"appStoreVersions","id":vid}}}}})
        print("item",s)
        s,d=call("PATCH",f"/v1/reviewSubmissions/{sub}",{"data":{"type":"reviewSubmissions","id":sub,"attributes":{"submitted":True}}})
        print("submitted patch",s,d.get("data",{}).get("attributes"))
    verify()
def verify():
    aid=app_id(); v=find_version(aid)
    assert v, "version missing"
    print("VERIFY version",VERSION,v["attributes"])
    s,d=call("GET",f"/v1/appStoreVersions/{v['id']}/build"); print("VERIFY build",(d.get("data") or {}).get("attributes"))
    s,d=call("GET",f"/v1/apps/{aid}/appAvailabilityV2"); print("VERIFY availability",s,(d.get("data") or {}).get("attributes"))
    # territories count
    s,d=call("GET",f"/v2/appAvailabilities/{aid}/territoryAvailabilities?limit=200")
    terr=d.get("data",[]); avail=sum(1 for t in terr if t["attributes"].get("available"))
    print(f"VERIFY territories total={len(terr)} available={avail}")
    s,d=call("GET",f"/v1/reviewSubmissions?filter[app]={aid}&filter[platform]=IOS&limit=10")
    for sub in d.get("data",[]): print("VERIFY submission",sub["id"],sub["attributes"])
    # products: subscription groups -> subscriptions -> US price
    s,d=call("GET",f"/v1/apps/{aid}/subscriptionGroups?limit=10")
    for g in d.get("data",[]):
        s2,d2=call("GET",f"/v1/subscriptionGroups/{g['id']}/subscriptions?limit=20")
        for subp in d2.get("data",[]):
            a=subp["attributes"]; print("APPLE_PRODUCT",a.get("productId"),a.get("subscriptionPeriod"),a.get("state"))
            s3,d3=call("GET",f"/v1/subscriptions/{subp['id']}/prices?filter[territory]=USA&limit=5&include=subscriptionPricePoint")
            for pr in d3.get("data",[]):
                print("APPLE_PRICE_US",a.get("productId"),pr.get("attributes"))
            for inc in d3.get("included",[]):
                print("APPLE_PRICE_POINT_US",a.get("productId"),inc.get("attributes"))
if __name__=="__main__":
    mode=sys.argv[1] if len(sys.argv)>1 else "verify"
    {"create-version":create_version,"submit":submit,"verify":verify}[mode]()
    print("ASC_DONE",mode)
