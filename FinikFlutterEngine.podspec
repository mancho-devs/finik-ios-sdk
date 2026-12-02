Pod::Spec.new do |s|
  s.name             = 'FinikFlutterEngine'
  s.version          = '3.50.0'
  s.summary          = 'A binary wrapper for the Finik Flutter engine.'
  s.homepage         = 'github.com'
  s.license          = { :type => 'MIT' }
  s.author           = { 'Finik' => 'engineering@quickpay.kg' }

  s.ios.deployment_target = '15.0'
  s.swift_version    = '5.0'

  s.source           = { :http => 'https://storage.googleapis.com/flutter_infra_release/flutter/371f77202a73e8dff57a8b3bff75bca55c090aee/ios-release/artifacts.zip' }
  s.vendored_frameworks = 'Flutter.xcframework'
  s.xcconfig = { 'OTHER_LDFLAGS' => '$(inherited) -ObjC -framework Flutter' }
end