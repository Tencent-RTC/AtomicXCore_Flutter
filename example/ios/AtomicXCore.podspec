# The public Pods index can lag the Flutter release. Use the same signed-off
# artifact and SHA-256 as Tencent-RTC/AtomicXCore_SwiftPM at tag 5.4.0.
Pod::Spec.new do |s|
  s.name = 'AtomicXCore'
  s.version = '5.4.0'
  s.summary = 'AtomicXCore iOS XCFramework'
  s.homepage = 'https://github.com/Tencent-RTC/AtomicXCore_SwiftPM/tree/5.4.0'
  s.authors = 'Tencent'
  s.license = { :type => 'Proprietary', :text => 'Copyright Tencent Ltd. All rights reserved.' }
  s.platform = :ios, '14.0'
  s.source = {
    :http => 'https://liteav.sdk.qcloud.com/app/tuikit/download/release/5.4/AtomicXCore_iOS_5.4.0.108_SDK.zip',
    :sha256 => 'e514f6e572f991e8173db1d1d557d9c3b35c5330a9fba8c91c3d2b29d4c97249'
  }
  s.vendored_frameworks = 'AtomicXCore.xcframework'
  s.dependency 'TXLiteAVSDK_Professional', '~> 13.6.21648'
  s.dependency 'TXIMSDK_Plus_iOS_XCFramework', '~> 9.1.7834'
  s.frameworks = 'CoreTelephony', 'Foundation', 'SystemConfiguration', 'UIKit'
  s.libraries = 'c++', 'sqlite3'
end
