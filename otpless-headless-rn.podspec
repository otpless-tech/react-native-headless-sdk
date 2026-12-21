require "json"

package = JSON.parse(File.read(File.join(__dir__, "package.json")))
folly_compiler_flags = '-DFOLLY_NO_CONFIG -DFOLLY_MOBILE=1 -DFOLLY_USE_LIBCPP=1 -Wno-comma -Wno-shorten-64-to-32'

Pod::Spec.new do |s|
  s.name         = "otpless-headless-rn"
  s.version      = package["version"]
  s.summary      = package["description"]
  s.homepage     = package["homepage"]
  s.license      = package["license"]
  s.authors      = package["author"]

  # OtplessBM 4.0.0 needs iOS 15.
  s.platforms    = { :ios => "15.0" }
  s.source       = { :git => "https://github.com/otpless-tech/react-native-headless-sdk.git", :tag => "#{s.version}" }

  s.source_files = "ios/**/*.{h,m,mm,swift}"

  s.dependency "React-Core"
  s.swift_versions = ['5.5']

  # The iOS SDK (OtplessBM 4.0.0, a prebuilt binary) comes from the -release repo as a
  # Swift package, not from CocoaPods. React Native's `spm_dependency` (0.75+) adds it to
  # this pod's target during `pod install`. Core only: the Facebook / Google add-ons are
  # separate products (OtplessBMFacebook / OtplessBMGoogle) that the app adds itself.
  unless defined?(spm_dependency)
    raise "otpless-headless-rn needs React Native 0.75 or later on iOS: it pulls the " \
          "OtplessBM SDK through Swift Package Manager (spm_dependency)."
  end
  spm_dependency(s,
    url: 'https://github.com/otpless-tech/otpless-headless-iOS-sdk-release',
    requirement: { kind: 'exactVersion', version: '4.0.0' },
    products: ['OtplessBM']
  )

  # Don't install the dependencies when we run `pod install` in the old architecture.
  if ENV['RCT_NEW_ARCH_ENABLED'] == '1' then
    s.compiler_flags = folly_compiler_flags + " -DRCT_NEW_ARCH_ENABLED=1"
    s.pod_target_xcconfig    = {
        "HEADER_SEARCH_PATHS" => "\"$(PODS_ROOT)/boost\"",
        "OTHER_CPLUSPLUSFLAGS" => "-DFOLLY_NO_CONFIG -DFOLLY_MOBILE=1 -DFOLLY_USE_LIBCPP=1",
        "CLANG_CXX_LANGUAGE_STANDARD" => "c++17"
    }
    s.dependency "React-Codegen"
    s.dependency "RCT-Folly"
    s.dependency "RCTRequired"
    s.dependency "RCTTypeSafety"
    s.dependency "ReactCommon/turbomodule/core"
  end
end
