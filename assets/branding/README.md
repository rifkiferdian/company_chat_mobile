# MK Chat Android branding

`mk_chat_logo.png` is the original transparent logo supplied by the project owner.
It is used unchanged as input to the Android launcher resource generator.

Regenerate launcher density resources from the project root:

```powershell
dart run flutter_launcher_icons
```

Configuration lives in `flutter_launcher_icons.yaml`. Android adaptive icons use
an ivory background and 16% foreground inset to leave room for launcher masks.
The API 33 override adds a monochrome themed icon using the notification vector.
Keep that override when updating branding.

The small notification resource is `android/app/src/main/res/drawable/ic_stat_chat.xml`:
a white two-bubble silhouette with transparent dots. Both FCM's manifest default
and foreground local notifications use this resource. The Go backend already
sends `Icon: "ic_stat_chat"`, so no backend change is required for this branding.

The notification accent is orange (`#FF6500`), configured in Android manifest
resources and foreground notification details. The launcher label is `MK Chat`.
