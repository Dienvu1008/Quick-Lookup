plugins { id("com.android.asset-pack") }

assetPack {
    packName.set("vi_pack")
    dynamicDelivery { deliveryType.set("fast-follow") }
}
