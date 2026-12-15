@echo off
cd /d "%~dp0"
call flutter create --org com.alexu --platforms=android --project-name echospot . || goto fail
call flutter pub add firebase_core firebase_auth cloud_firestore firebase_storage provider http image_picker || goto fail
set M=android\app\src\main\AndroidManifest.xml
findstr /c:"android.permission.INTERNET" %M% >nul || powershell -NoProfile -Command "(Get-Content '%M%') -replace '<application', '<uses-permission android:name=''android.permission.INTERNET''/> <application' | Set-Content -Encoding ascii '%M%'"
call npm install -g firebase-tools || goto fail
call firebase login || goto fail
call dart pub global activate flutterfire_cli || goto fail
call dart pub global run flutterfire_cli:flutterfire configure --platforms=android || goto fail
echo.
echo DONE. Now publish the two rules files in Firebase Console, then run: flutter run
pause
exit /b 0
:fail
echo.
echo FAILED. Take a screenshot of the error above.
pause
exit /b 1
