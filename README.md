# Bluefruit Playground

Circuit Playground Bluefruit is the most fun you can have with a circuit board – and Bluefruit Playground makes it even better.

Connect Bluefruit Playground to a Circuit Playground Bluefruit board and you can:

* Control LED color & animation
* View continuous light sensor readings
* View state of built-in buttons & switch
* Turn CPB into a musical instrument
* View orientation based on accelerometer data
* View temperature readings

...all without soldering or writing a single line of code!

**Important:** Open this project in Xcode by using the .xcworkspace file and not the .xcodeproj file

## Debugging on a physical iPhone

For Bluetooth connection, service-discovery, notification, and live sensor-update
problems, use the physical-device workflow in
[docs/ios-live-device-debugging.md](docs/ios-live-device-debugging.md). It covers
building and launching on a connected iPhone, attaching LLDB, and the BLE
breakpoints needed to distinguish a failed subscription, missing sensor packets,
and a dropped connection.

## Feather nRF52840 Sense: System OFF

The firmware at `arduino_code/bluefruit_playground/bluefruit_playground.ino` supports a low-power System OFF mode when running on an Adafruit Feather nRF52840 Sense.

1. Press and hold the **User** button (the button that is not labelled `RESET`) for at least two seconds.
2. Release the button. The NeoPixel flashes green three times, then all board LEDs turn off.
3. The board disconnects from Bluefruit Playground and stops BLE advertising and sensor notifications. It is now in System OFF.
4. Briefly press the **User** button to wake it. The board resets, restarts BLE advertising, and can be connected again from the app.

The `RESET` button also restarts the board, but it does not enter or wake the normal System OFF flow.

Sources used for this behaviour:

* [Nordic nRF52840 Product Specification: POWER](https://docs.nordicsemi.com/r/bundle/ps_nrf52840/page/power.html) - defines System OFF behaviour and wake/reset sources.
* [Nordic nRF52840 Product Specification: Sleep current](https://docs.nordicsemi.com/r/bundle/ps_nrf52840/page/_tmp/nrf52840/autodita/current/parameters.i_sleep.html) - lists typical current draw for System OFF and other sleep states.
* [Adafruit Feather nRF52840 Sense pinouts](https://learn.adafruit.com/adafruit-feather-sense/pinouts) - identifies the `RESET` button, User button (`D7` in Arduino), NeoPixel (`D8`), and status LEDs.
* [Adafruit Feather nRF52840 Sense power management](https://learn.adafruit.com/adafruit-feather-sense/power-management) - documents USB, LiPo, regulator, battery-monitor, and `EN` pin power behaviour for the Feather board.

## Feather nRF52840 Sense: Orientation unavailable

The app deliberately hides the **Orientation** module for Feather nRF52840
Sense boards. Although the board firmware advertises Adafruit's Quaternion BLE
service, subscribing to `ADAF0D01-C332-42A8-93BD-25E905756CB8` has been observed
to send an initial zero-valued packet and then intermittently disconnect the
BLE link with `CBErrorDomain Code=6` (connection timeout). Other sensor streams
continue to work. The service remains available for board models with a reliable
Quaternion stream.

The issue is firmware-side; no change is made to Arduino's installed
`BLEAdafruitService` library. Do not enable the module for Feather Sense until
the board firmware's Quaternion implementation has been repaired and validated
on a physical device.
