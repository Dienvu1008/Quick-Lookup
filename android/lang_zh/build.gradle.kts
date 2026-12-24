// Asset pack lang_zh (ADR 0004). Its assets are copied from a dataset release by
// tool/prepare_asset_packs.ps1 and are never committed.
plugins { id("com.android.asset-pack") }

assetPack {
    packName.set("lang_zh")
    dynamicDelivery { deliveryType.set("on-demand") }
}
