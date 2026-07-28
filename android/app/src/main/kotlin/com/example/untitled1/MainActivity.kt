package com.example.untitled1

import io.flutter.embedding.android.FlutterFragmentActivity

// local_auth يتطلب FlutterFragmentActivity وليس FlutterActivity
// وإلا فشل فتح نافذة البصمة (BiometricPrompt) على أندرويد
class MainActivity : FlutterFragmentActivity()
