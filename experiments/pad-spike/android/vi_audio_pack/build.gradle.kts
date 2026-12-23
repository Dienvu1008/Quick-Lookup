plugins { id("com.android.asset-pack") }

assetPack {
    packName.set("vi_audio_pack")
    dynamicDelivery { deliveryType.set("on-demand") }
}
