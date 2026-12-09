# Rilis Android SiBekas Mobile

APK rilis memakai API HTTPS PWS. Gunakan tag versi dan keystore tim yang sama untuk GitHub Releases dan Bitrise agar APK dari kedua tempat dapat saling memperbarui.

## GitHub Releases

1. Setelah commit yang akan dirilis masuk ke repositori tim, buat tag versi yang sesuai dengan `pubspec.yaml`.
2. Simpan keystore dalam Base64 sebagai secret `ANDROID_KEYSTORE_BASE64`. Simpan `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, dan `ANDROID_KEY_PASSWORD` sebagai secret.
3. Jalankan workflow **Android release** dengan tag tersebut. Workflow menjalankan analisis dan tes, membangun APK, memverifikasi tanda tangan, dan memasang `sibekas-release.apk` pada draft GitHub Release.
4. Uji instalasi APK dan periksa alur checkout, aksi penjual/petugas, dan konfirmasi pembeli dengan akun uji di PWS. Gunakan draft tersebut untuk publikasi akhir.

## Bitrise

1. Hubungkan repositori tim dan gunakan `bitrise.yml` dari repositori. Pilih stack Android dengan Java 21.
2. Unggah keystore yang sama di **Code Signing** beserta alias dan kata sandinya.
3. Jalankan workflow `android_release` pada tag yang sama. Langkah **Android Sign** menandatangani APK dan langkah **Deploy to Bitrise.io** mengunggah `sibekas-release.apk` ke **Artifacts**.

[Panduan GitHub Releases](https://docs.github.com/en/repositories/releasing-projects-on-github/managing-releases-in-a-repository) · [Panduan Android Sign di Bitrise](https://docs.bitrise.io/en/bitrise-ci/code-signing/android-code-signing/android-code-signing-using-the-android-sign-step)
