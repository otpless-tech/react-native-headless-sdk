<p align="center">
  <img src="https://github.com/otpless-tech/Otpless-iOS-SDK/blob/main/otpless.svg" height="80"/>
</p>


# OTPLESS react native headless SDK

The new Authentication SDK offers significantly improved speed, reliability, and security, ensuring a seamless authentication and integration experience. We strongly recommend upgrading by removing the old SDK and following the steps below.

## Install OTPLESS SDK Dependency

[![npm version](https://badge.fury.io/js/otpless-headless-rn.svg)](https://badge.fury.io/js/otpless-headless-rn)
[![npm downloads](https://img.shields.io/npm/dm/otpless-headless-rn.svg)](https://www.npmjs.com/package/otpless-headless-rn)


## Installation
Install the OTPLESS SDK dependency by running the following command in your terminal at the root of your React Native project:

```
npm i otpless-headless-rn
```

### iOS requirements (3.2.0+)

- **React Native 0.75 or later** and **iOS 15.0 or later**.
- The iOS SDK (`OtplessBM` 4.0.0, a prebuilt binary) comes from [otpless-headless-iOS-sdk-release](https://github.com/otpless-tech/otpless-headless-iOS-sdk-release) through **Swift Package Manager**, not as a CocoaPods pod. `pod install` adds the package to the project for you (React Native's `spm_dependency`). There is nothing to add to your `Podfile`.
- Set your Podfile's `platform :ios` (and the app target's deployment target) to 15.0 or later.
- If you get linker errors with a static setup, build with `USE_FRAMEWORKS=dynamic pod install` (see React Native's note on Swift packages and static linking).

#### Native Facebook / Google login (iOS)

The Facebook and Google add-ons are separate products of the same Swift package. If you used `pod 'OtplessBM/FacebookSupport'` or `pod 'OtplessBM/GoogleSupport'` before 3.2.0, remove those lines from your `Podfile`. Then add the add-ons to your app target instead:

1. In Xcode, open your app's `.xcworkspace`, then **File > Add Package Dependencies…**
2. Enter `https://github.com/otpless-tech/otpless-headless-iOS-sdk-release`, choose **Exact Version** `4.0.0`.
3. Add `OtplessBMFacebook` and/or `OtplessBMGoogle` to your app target. Don't add `OtplessBM` to the app target; the package already links it.

Adding only the Facebook or Google SDK, without these products, doesn't enable native login with the binary SDK. The Facebook / Google `Info.plist` keys and the `registerFBApp` calls stay as before.

# Configure Sign up/Sign in

### Import

```javascript
import { OtplessHeadlessModule } from 'otpless-headless-rn';
```


```javascript
const headlessModule = new OtplessHeadlessModule();
```

```javascript
useEffect(() => {
      headlessModule.initialize("YOUR_APPID")
      headlessModule.setResponseCallback(onHeadlessResult);
      return () => {
          headlessModule.clearListener();
          headlessModule.cleanup();
      };
  }, []);
```

### SSL pinning (optional)

SSL pinning is **off by default**; the two-argument `initialize` call above behaves exactly as before. To opt in, pass a third `options` argument:

```javascript
headlessModule.initialize("YOUR_APPID", null, { sslPinning: 'enabled' });
```

```ts
type OtplessSslPinning = 'enabled' | 'disabled';
type OtplessConfig = { disableOtpAutoRead?: string };
interface OtplessInitOptions { sslPinning?: OtplessSslPinning; config?: OtplessConfig }
initialize(appId: string, loginUri?: string | null, options?: OtplessInitOptions): void
```

When enabled, the native SDK pins the TLS certificate of `sigma.otpless.app` on both Android and iOS. If the pin does not match (for example behind an intercepting proxy such as Charles or Proxyman), the SDK **fails closed**: no request leaves the device and you receive `FAILED` with `statusCode` `5004` (see [Response Handling](#response-handling)). If your organisation runs a corporate proxy or a network allowlist, make sure `sigma.otpless.app` is reachable directly with its original certificate.

Requires `io.github.otpless-tech:otpless-headless-sdk` >= 2.0.1 on Android and `OtplessBM` >= 3.0.1 on iOS (both pulled in automatically by this package).

### Disabling OTP auto-read (Android, 3.1.0+)

By default the Android SDK registers the SMS / WhatsApp zero-tap OTP auto-read receivers. SNA-only integrations can turn them off for an `initialize` call:

```javascript
headlessModule.initialize("YOUR_APPID", null, { config: { disableOtpAutoRead: 'true' } });
```

Auto-read stays on when the key is absent or its value is anything other than exactly `'true'`. Unknown keys and non-string values are dropped. Changing it requires calling `initialize` again. iOS has no OTP auto-read and ignores `config`. Requires `otpless-headless-sdk` 2.3.0+ (this package pulls in 2.4.0).

### SIM binding monitor (Android, 3.1.0+)

Get notified when the SIM binding state changes: `ENABLED` after a binding is saved, `DISABLED` when it is cleared, or when the bound SIM is removed while the monitor is registered.

```javascript
// after initialize()
headlessModule.setSimBindingCallback(({ state }) => {
  console.log('SIM binding:', state); // 'ENABLED' | 'DISABLED'
});
await headlessModule.registerSimBindingMonitor(); // resolves true once registered

// later
headlessModule.unregisterSimBindingMonitor();
headlessModule.setSimBindingCallback(null); // removes the callback
```

```ts
type SimBindingState = 'ENABLED' | 'DISABLED';
registerSimBindingMonitor(): Promise<boolean>
unregisterSimBindingMonitor(): void
setSimBindingCallback(callback: ((event: { state: SimBindingState }) => void) | null): void
```

- Call `initialize()` before `setSimBindingCallback`, so the event emitter exists. Each call replaces the previous callback.
- `unregisterSimBindingMonitor()` stops watching for SIM removal but keeps the callback for save / clear events.
- Same API as `otpless-headless-rn-lite`. On iOS all three are no-ops and `registerSimBindingMonitor()` resolves `false`, because the iOS SDK has no SIM binding monitor.

### Device integrity

As of 3.2.0 this package pulls in `otpless-headless-sdk` 2.4.0 (Android) and `OtplessBM` 4.0.0 (iOS, from `otpless-headless-iOS-sdk-release`). Device integrity attestation needs no JavaScript API on either platform:

- **Android — Google Play Integrity.** Internal to the native SDK. Your app must be distributed through Google Play and linked to a Play Console project for attestation to succeed. Setup does not delay `initialize`; when Play Integrity is not mandatory for your app, the SDK waits up to 5 seconds for the token before sending the intent.
- **iOS — Apple App Attest (iOS 14+).** Internal to `OtplessBM` and switched on per app by OTPLESS through the merchant config. It runs in the background after `SDK_READY` and never delays or fails an authentication. Without any entitlement Apple issues development keys; for App Store / TestFlight builds add the `com.apple.developer.devicecheck.appattest-environment` entitlement with the value `production` to your app's entitlements file. The simulator and unsupported devices are skipped.

# Initiate Authentication

## Phone Auth

### Request 
```javascript 
const startPhoneAuth = (phoneNumber: string, countryCode: string) => {
  const request = {
      phone: phoneNumber,
      countryCode
  };
  headlessModule.start(request);
};
```

### Verify 

```javascript
const verifyPhoneOtp = (phoneNumber: string, countryCode: string, otp: string) => {
  const request = {
      phone: phoneNumber,
      countryCode,
      otp
  };
  headlessModule.start(request);
};
```

# Response Handling

```javascript
const onHeadlessResult = (result: any) => {
  headlessModule.commitResponse(result);
  const responseType = result.responseType;

  switch (responseType) {
    case "SDK_READY": {
      // Notify that SDK is ready
      console.log("SDK is ready");
      break;
    }
    case "FAILED": {
      if (result.statusCode == 5003) {
        // SDK initialization failed (e.g. invalid appId or network unavailable)
        console.log("SDK initialization failed");
      } else if (result.statusCode == 5004) {
        // SSL pin validation failed. Only emitted when `initialize` was called
        // with `{ sslPinning: 'enabled' }`. The SDK sent nothing to the server;
        // the connection to sigma.otpless.app is being intercepted or its
        // certificate does not match the expected pin.
        // result.response = { errorCode: "5004", errorMessage: "SSL pin validation failed" }
        console.log("SSL pin validation failed");
      } else {
        console.log("SDK failed", result.statusCode);
      }
      break;
    }
    case "INITIATE": {
      // Notify that headless authentication has been initiated
      if (result.statusCode == 200) {
        console.log("Headless authentication initiated");
        const authType = result.response.authType; // This is the authentication type
        if (authType === "OTP") {
          // Take user to OTP verification screen
        } else if (authType === "SILENT_AUTH") {
          // Handle Silent Authentication initiation by showing 
          // loading status for SNA flow.
        }
      } else {
        // Handle initiation error. 
        // To handle initiation error response, please refer to the error handling section.
        if (Platform.OS === 'ios') {
            handleInitiateErrorIOS(result.response);
        } else if (Platform.OS === 'android') {
            handleInitiateErrorAndroid(result.response);
        }
      }
      break;
    }
    case "OTP_AUTO_READ": {
        // OTP_AUTO_READ is triggered only in Android devices for WhatsApp and SMS.
      if (Platform.OS === "android") {
        const otp = result.response.otp;
        console.log(`OTP Received: ${otp}`);
      }
      break;
    }
    case "VERIFY": {
        // notify that verification has failed.
        if (result.response.authType == "SILENT_AUTH") {
            if (result.statusCode == 9106) {
                // Silent Authentication and all fallback authentication methods in SmartAuth have failed.
                //  The transaction cannot proceed further. 
                // Handle the scenario to gracefully exit the authentication flow 
            }  else {
                // Silent Authentication failed. 
                // If SmartAuth is enabled, the INITIATE response 
                // will include the next available authentication method configured in the dashboard.
            }
        } else {
            // To handle verification failed response, please refer to the error handling section.
            if (Platform.OS === 'ios') {
                handleVerifyErrorIOS(result.response);
            } else if (Platform.OS === 'android') {
                handleVerifyErrorAndroid(result.response);
            }
        }

      break;
    }
    case "DELIVERY_STATUS": {
        // This function is called when delivery is successful for your authType.
        const authType = result.response.authType;
        // It is the authentication type (OTP, MAGICLINK, OTP_LINK) for which the delivery status is being sent
        const deliveryChannel = result.response.deliveryChannel;
        // It is the delivery channel (SMS, WHATSAPP, etc) on which the authType has been delivered
    }

    case "ONETAP": {
      const token = result.response.token;
      if (token != null) {
        console.log(`OneTap Data: ${token}`);
      // Process token and proceed. 
      }
      break;
    }
    case "FALLBACK_TRIGGERED": {
    // A fallback occurs when an OTP delivery attempt on one channel fails,  
    // and the system automatically retries via the subsequent channel selected on Otpless Dashboard.  
    // For example, if a merchant opts for SmartAuth with primary channal as WhatsApp and secondary channel as SMS,
    // in that case, if OTP delivery on WhatsApp fails, the system will automatically retry via SMS.
    // The response will contain the deliveryChannel to which the OTP has been sent.
      if (response.response.deliveryChannel != null) {
          const newDeliveryChannel = response.response.deliveryChannel 
          // This is the deliveryChannel to which the OTP has been sent
      }
      break;
    }
    default: {
      console.warn(`Unknown response type: ${responseType}`);
      break;
    }
  }

};
```

## Android manifest update
Add Network Security Config inside your android/app/src/main/AndroidManifest.xml file into your <application> code block (Only required if you are using the SNA feature):

```xml
android:networkSecurityConfig="@xml/otpless_network_security_config"
```

## Ios info.plist update

Add the following block to your info.plist file (Only required if you are using the SNA feature):

```xml
<dict>
	<key>NSAllowsArbitraryLoads</key>
	<true/>
	<key>NSExceptionDomains</key>
	<dict>
		<key>80.in.safr.sekuramobile.com</key>
		<dict>
			<key>NSIncludesSubdomains</key>
			<true/>
			<key>NSTemporaryExceptionAllowsInsecureHTTPLoads</key>
			<true/>
			<key>NSTemporaryExceptionMinimumTLSVersion</key>
			<string>TLSv1.1</string>
		</dict>
		<key>partnerapi.jio.com</key>
		<dict>
			<key>NSIncludesSubdomains</key>
			<true/>
			<key>NSTemporaryExceptionAllowsInsecureHTTPLoads</key>
			<true/>
			<key>NSTemporaryExceptionMinimumTLSVersion</key>
			<string>TLSv1.1</string>
		</dict>
	</dict>
</dict>
```

</br></br></br>
# Note 

For complete documentation and other login feature explore, follow the following guide here:  [installation guide here](https://otpless.com/docs/frontend-sdks/app-sdks/react-native/new/headless/headless)

## Author

[OTPLESS](https://otpless.com), developer@otpless.com
