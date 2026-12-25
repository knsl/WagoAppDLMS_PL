# WAGO PLC Libraries Documentation

> **Comprehensive reference for WAGO PLC libraries with 200+ function blocks, detailed examples, and professional integration patterns for industrial automation applications.**

[![Documentation Status](https://img.shields.io/badge/docs-complete-brightgreen.svg)](https://github.com/TPPS999/wago_libs)
[![Libraries](https://img.shields.io/badge/libraries-200%2B-blue.svg)](#available-libraries)



**Most Popular Categories:**
- 🏢 [Building Automation](#building-automation--knxeib) - KNX/EIB, BACnet, Room Control
- 🔌 [Communication & Networking](#communication--networking) - Modbus, HTTP, SNMP, Socket
- ⚡ [Hardware Control](#hardware-control--monitoring) - I/O Modules, Power Measurement
- 🏭 [Industrial Protocols](#industrial-protocols--standards) - HART, EnOcean, M-Bus

---

## 📚 Available Libraries

### 🏢 Building Automation & KNX/EIB

| Library | Description | Documentation |
|---------|-------------|---------------|
| **WagoAppKNX** | Complete KNX/EIB TP1 communication with comprehensive DPT support | [📖 Docs](../../.github/skills/wagoappknx/SKILL.md) |
| **WagoSysBACnet** | Complete BACnet protocol stack with objects and services | [📖 Docs](../../.github/skills/wagosysbacnet/SKILL.md) |
| **WagoSolRoomApp** | Room automation functions for lighting and HVAC control | [📖 Docs](../../.github/skills/wagosolroomapp/SKILL.md) |
| **WagoSolWeihenstephan** | Weihenstephan protocol server implementation | [📖 Docs](../../.github/skills/wagosolweihenstephan/SKILL.md) |
| **WagoTypesBACnet** | BACnet protocol type definitions and object structures | [📖 Docs](../../.github/skills/wagotypesbacnet/SKILL.md) |
| **WagoSysVisuBACnet** | BACnet visualization support | [📖 Docs](../../.github/skills/wagosysvisubacnet/SKILL.md) |

### 🔌 Communication & Networking

| Library | Description | Documentation |
|---------|-------------|---------------|
| **WagoAppSocket** | Socket communication (TCP/UDP clients/servers, broadcast, multicast) | [📖 Docs](../../.github/skills/wagoappsocket/SKILL.md) |
| **WagoAppHTTP** | HTTP/HTTPS client functionality for web service integration | [📖 Docs](../../.github/skills/wagoapphttp/SKILL.md) |
| **WagoAppFTP** | FTP, FTPS, and SFTP client services for file transfer | [📖 Docs](../../.github/skills/wagoappftp/SKILL.md) |
| **WagoAppSNMP** | SNMP v1/v3 management and trap functionality | [📖 Docs](../../.github/skills/wagoappsnmp/SKILL.md) |
| **WagoAppPlcModbus** | Comprehensive Modbus master/slave implementation | [📖 Docs](../../.github/skills/wagoappplcmodbus/SKILL.md) |
| **WagoAppSunspec** | SunSpec communication library for solar inverters | [📖 Docs](../../.github/skills/wagoappsunspec/SKILL.md) |
| **WagoAppSiemensS7Protocol** | Siemens S7 protocol communication | [📖 Docs](../../.github/skills/wagoappsiemenss7protocol/SKILL.md) |
| **WagoSysSocket** | Low-level socket operations and BSD socket interface | Documentation unavailable in this checkout |
| **WagoSysBSDSocket** | BSD socket implementation with POSIX-like API | [📖 Docs](../../.github/skills/wagosysbsdsocket/SKILL.md) |
| **WagoSysSSL** | SSL/TLS encryption for secure communications | [📖 Docs](../../.github/skills/wagosysssl/SKILL.md) |
| **WagoSysCurl** | HTTP client library with cURL functionality | [📖 Docs](../../.github/skills/wagosyscurl/SKILL.md) |
| **WagoSysCloud** | Cloud connectivity and agent communication | [📖 Docs](../../.github/skills/wagosyscloud/SKILL.md) |

### 📡 Serial Communication

| Library | Description | Documentation |
|---------|-------------|---------------|
| **WagoAppSerial_GENIbus** | GENIbus protocol for GRUNDFOS devices | [📖 Docs](../../.github/skills/wagoappserial-genibus/SKILL.md) |
| **WagoAppSerial_Fitron** | Fitron device communication | [📖 Docs](../../.github/skills/wagoappserial-fitron/SKILL.md) |
| **WagoAppSerial_3964R_RK512** | 3964R and RK512 protocols | [📖 Docs](../../.github/skills/wagoappserial-3964r-rk512/SKILL.md) |
| **WagoAppSerial_Modem** | Modem handling and control | Documentation unavailable in this checkout |
| **WagoAppSerial_Scanner** | Barcode scanner integration | [📖 Docs](../../.github/skills/wagoappserial-scanner/SKILL.md) |
| **WagoAppSerial_Sms** | SMS sending/receiving via GSM modems | [📖 Docs](../../.github/skills/wagoappserial-sms/SKILL.md) |
| **WagoAppSerial_NMEA** | NMEA sentence processing for GPS/marine devices | [📖 Docs](../../.github/skills/wagoappserial-nmea/SKILL.md) |
| **WagoAppSerial_ebmBus** | ebmBus protocol for motor control | [📖 Docs](../../.github/skills/wagoappserial-ebmbus/SKILL.md) |
| **WagoAppDLMS** | DLMS communication for smart meters | [📖 Docs](../../.github/skills/wagoappdlms/SKILL.md) |
| **WagoSysSerial** | Low-level serial communication interface | [📖 Docs](../../.github/skills/wagosysserial/SKILL.md) |
| **WagoSysModem** | Modem control and AT command interface | [📖 Docs](../../.github/skills/wagosysmodem/SKILL.md) |

### 🏭 Industrial Protocols & Standards

| Library | Description | Documentation |
|---------|-------------|---------------|
| **WagoAppM_Bus** | M-Bus master for utility meter reading | [📖 Docs](../../.github/skills/wagoappm-bus/SKILL.md) |
| **WagoAppMP_Bus** | MP-Bus for BELIMO HVAC devices | [📖 Docs](../../.github/skills/wagoappmp-bus/SKILL.md) |
| **WagoAppSMI** | SMI (Standard Motor Interface) for blind/shutter control | [📖 Docs](../../.github/skills/wagoappsmi/SKILL.md) |
| **WagoAppHART** | HART protocol for process automation | [📖 Docs](../../.github/skills/wagoapphart/SKILL.md) |
| **WagoAppEnocean** | EnOcean wireless sensor/actuator communication | [📖 Docs](../../.github/skills/wagoappenocean/SKILL.md) |
| **WagoSysDps** | PROFIBUS DP slave functionality | [📖 Docs](../../.github/skills/wagosysdps/SKILL.md) |

### 🚗 CANopen & CAN Communication

| Library | Description | Documentation |
|---------|-------------|---------------|
| **WagoSysCan** | CAN interface and CANopen stack implementation | Documentation unavailable in this checkout |
| **WagoTypesCan** | CAN communication type definitions and enumerations | [📖 Docs](../../.github/skills/wagotypescan/SKILL.md) |
| **WagoTypesCanExtra** | Extended CAN type definitions | [📖 Docs](../../.github/skills/wagotypescanextra/SKILL.md) |

### ⚡ Hardware Control & Monitoring

| Library | Description | Documentation |
|---------|-------------|---------------|
| **WagoAppPowerMeasurement** | Power measurement modules (750-493/494/495) | [📖 Docs](../../.github/skills/wagoapppowermeasurement/SKILL.md) |
| **WagoAppPowerSupply** | Power supply module control and monitoring | [📖 Docs](../../.github/skills/wagoapppowersupply/SKILL.md) |
| **WagoAppStepper** | Stepper motor control (750-670/671/672/673) | [📖 Docs](../../.github/skills/wagoappstepper/SKILL.md) |
| **WagoAppSolenoid** | Proportional valve control (750-632/1632) | [📖 Docs](../../.github/skills/wagoappsolenoid/SKILL.md) |
| **WagoAppFuse** | Electronic fuse management (787-series) | Documentation unavailable in this checkout |
| **WagoAppIOLink** | IO-Link master configuration and device handling | [📖 Docs](../../.github/skills/wagoappiolink/SKILL.md) |
| **WagoAppVibrationMonitoring** | Vibration monitoring systems | [📖 Docs](../../.github/skills/wagoappvibrationmonitoring/SKILL.md) |
| **WagoAppSafety** | Safety system communication and diagnostics | [📖 Docs](../../.github/skills/wagoappsafety/SKILL.md) |
| **WagoSysEdgeController** | Edge computing functionality | [📖 Docs](../../.github/skills/wagosysedgecontroller/SKILL.md) |
| **WagoSysProcessorLoad** | CPU load monitoring and performance analysis | [📖 Docs](../../.github/skills/wagosysprocessorload/SKILL.md) |

### 🔌 K-Bus & I/O Module Support

| Library | Description | Documentation |
|---------|-------------|---------------|
| **WagoSysKbusServices** | K-Bus terminal services and configuration | [📖 Docs](../../.github/skills/wagosyskbusservices/SKILL.md) |
| **WagoSysKbusTerminalControl** | Terminal control and process data exchange | [📖 Docs](../../.github/skills/wagosyskbusterminalcontrol/SKILL.md) |
| **WagoSysKbusAsyncCom** | Asynchronous K-Bus communication | [📖 Docs](../../.github/skills/wagosyskbusasynccom/SKILL.md) |
| **WagoSysKbusModule** | Standard K-Bus module function blocks | [📖 Docs](../../.github/skills/wagosyskbusmodule/SKILL.md) |
| **WagoSysFieldbusModule** | Fieldbus-connected module support | [📖 Docs](../../.github/skills/wagosysfieldbusmodule/SKILL.md) |
| **WagoSysModuleBase** | Base classes for module implementations | [📖 Docs](../../.github/skills/wagosysmodulebase/SKILL.md) |
| **WagoSysDynamicIoMapping** | Dynamic I/O mapping and configuration | [📖 Docs](../../.github/skills/wagosysdynamiciomapping/SKILL.md) |

### 🌡️ Temperature & Analog Input Modules

| Library | Description | Documentation |
|---------|-------------|---------------|
| **WagoSysModule_750_450** | Temperature input module (RTD/TC/Voltage) | [📖 Docs](../../.github/skills/wagosysmodule-750-450/SKILL.md) |
| **WagoSysModule_750_451** | Temperature input module (RTD/TC) | [📖 Docs](../../.github/skills/wagosysmodule-750-451/SKILL.md) |
| **WagoSysModule_750_463** | Thermocouple input module (2-channel) | [📖 Docs](../../.github/skills/wagosysmodule-750-463/SKILL.md) |
| **WagoSysModule_750_464** | Thermocouple input module (4-channel) | [📖 Docs](../../.github/skills/wagosysmodule-750-464/SKILL.md) |
| **WagoSysModule_75x_458** | 8-channel analog input | [📖 Docs](../../.github/skills/wagosysmodule-75x-458/SKILL.md) |
| **WagoSysModule_75x_461** | Analog input module (single-ended) | [📖 Docs](../../.github/skills/wagosysmodule-75x-461/SKILL.md) |
| **WagoSysModule_75x_469** | High-precision analog input (thermocouple) | [📖 Docs](../../.github/skills/wagosysmodule-75x-469/SKILL.md) |
| **WagoSysModule_75x_471** | Universal analog input | [📖 Docs](../../.github/skills/wagosysmodule-75x-471/SKILL.md) |
| **WagoSysModule_75x_481** | Thermocouple input module | [📖 Docs](../../.github/skills/wagosysmodule-75x-481/SKILL.md) |
| **WagoSysModule_75x_486** | 8-channel voltage/current input | [📖 Docs](../../.github/skills/wagosysmodule-75x-486/SKILL.md) |
| **WagoSysModule_75x_487** | 8-channel thermocouple input | [📖 Docs](../../.github/skills/wagosysmodule-75x-487/SKILL.md) |
| **WagoSysModule_75x_489** | 4-channel current/voltage input | [📖 Docs](../../.github/skills/wagosysmodule-75x-489/SKILL.md) |
| **WagoSysModule_75x_496** | 4-channel RTD input | [📖 Docs](../../.github/skills/wagosysmodule-75x-496/SKILL.md) |
| **WagoSysModule_75x_497** | 8-channel RTD input | [📖 Docs](../../.github/skills/wagosysmodule-75x-497/SKILL.md) |
| **WagoSysModule_75x_498** | RTD/resistance input module | [📖 Docs](../../.github/skills/wagosysmodule-75x-498/SKILL.md) |

### 📤 Analog Output Modules

| Library | Description | Documentation |
|---------|-------------|---------------|
| **WagoSysModule_75x_562** | 2-channel analog output (voltage/current) | [📖 Docs](../../.github/skills/wagosysmodule-75x-562/SKILL.md) |
| **WagoSysModule_75x_563** | 4-channel analog output module | [📖 Docs](../../.github/skills/wagosysmodule-75x-563/SKILL.md) |
| **WagoSysModule_75x_564** | 4-channel current output module | [📖 Docs](../../.github/skills/wagosysmodule-75x-564/SKILL.md) |
| **WagoSysModule_75x_597** | 8-channel voltage output module | [📖 Docs](../../.github/skills/wagosysmodule-75x-597/SKILL.md) |

### 🔌 Digital I/O & Special Function Modules

| Library | Description | Documentation |
|---------|-------------|---------------|
| **WagoSysModule_750_630** | RTC module with calendar functions | [📖 Docs](../../.github/skills/wagosysmodule-750-630/SKILL.md) |
| **WagoSysModule_750_636** | DeviceNet slave module | [📖 Docs](../../.github/skills/wagosysmodule-750-636/SKILL.md) |
| **WagoSysModule_750_642** | Incremental encoder interface | [📖 Docs](../../.github/skills/wagosysmodule-750-642/SKILL.md) |
| **WagoSysModule_750_643** | 2-channel encoder interface | [📖 Docs](../../.github/skills/wagosysmodule-750-643/SKILL.md) |
| **WagoSysModule_75x_511** | PWM output module | [📖 Docs](../../.github/skills/wagosysmodule-75x-511/SKILL.md) |
| **WagoSysModule_75x_632** | Proportional valve output (single channel) | [📖 Docs](../../.github/skills/wagosysmodule-75x-632/SKILL.md) |
| **WagoSysModule_75x_633** | Encoder interface module (SSI/incremental) | [📖 Docs](../../.github/skills/wagosysmodule-75x-633/SKILL.md) |
| **WagoSysModule_75x_635** | Profibus master module | [📖 Docs](../../.github/skills/wagosysmodule-75x-635/SKILL.md) |
| **WagoSysModule_75x_640** | 16-channel relay output | [📖 Docs](../../.github/skills/wagosysmodule-75x-640/SKILL.md) |
| **WagoSysModule_75x_644** | 4-channel relay output | [📖 Docs](../../.github/skills/wagosysmodule-75x-644/SKILL.md) |
| **WagoSysModule_75x_645** | Digital input/output module | [📖 Docs](../../.github/skills/wagosysmodule-75x-645/SKILL.md) |
| **WagoSysModule_75x_655** | DeviceNet master module | [📖 Docs](../../.github/skills/wagosysmodule-75x-655/SKILL.md) |
| **WagoSysModule_75x_657** | Ethernet TCP/IP module | [📖 Docs](../../.github/skills/wagosysmodule-75x-657/SKILL.md) |
| **WagoSysModule_75x_658** | CAN gateway module | [📖 Docs](../../.github/skills/wagosysmodule-75x-658/SKILL.md) |
| **WagoSysModule_75x_677** | Incremental encoder interface (multi-channel) | [📖 Docs](../../.github/skills/wagosysmodule-75x-677/SKILL.md) |

### 🏗️ KNX/EIB Communication Modules

| Library | Description | Documentation |
|---------|-------------|---------------|
| **WagoSysModule_753_646** | KNX/EIB TP1 master module for building automation | [📖 Docs](../../.github/skills/wagosysmodule-753-646/SKILL.md) |
| **WagoSysModule_753_647** | CAN master module (753 series) with DALI functionality | [📖 Docs](../../.github/skills/wagosysmodule-753-647/SKILL.md) |
| **WagoSysModule_753_649** | Ethernet switch module (753 series) | [📖 Docs](../../.github/skills/wagosysmodule-753-649/SKILL.md) |
| **WagoSysModule_753_163x** | Fieldbus coupler modules | [📖 Docs](../../.github/skills/wagosysmodule-753-163x/SKILL.md) |
| **WagoSysModule_753_1646** | Advanced communication module | [📖 Docs](../../.github/skills/wagosysmodule-753-1646/SKILL.md) |

### 🔬 Specialized Modules

| Library | Description | Documentation |
|---------|-------------|---------------|
| **WagoSysModule_75x_1491** | Strain gauge input module | [📖 Docs](../../.github/skills/wagosysmodule-75x-1491/SKILL.md) |
| **WagoSysModule_75x_1632** | Multi-channel proportional valve output | [📖 Docs](../../.github/skills/wagosysmodule-75x-1632/SKILL.md) |
| **WagoSysModule_75x_1657** | Ethernet switch module | [📖 Docs](../../.github/skills/wagosysmodule-75x-1657/SKILL.md) |

### ☁️ Data Management & Cloud

| Library | Description | Documentation |
|---------|-------------|---------------|
| **WagoAppInfluxDB** | InfluxDB v1.x/v2.0 time-series database integration | [📖 Docs](../../.github/skills/wagoappinfluxdb/SKILL.md) |
| **WagoAppSQL_MySQL** | MySQL database connectivity | [📖 Docs](../../.github/skills/wagoappsql-mysql/SKILL.md) |
| **WagoAppSQL_MsSQL** | Microsoft SQL Server integration | [📖 Docs](../../.github/skills/wagoappsql-mssql/SKILL.md) |
| **WagoAppJSON** | JSON parsing, creation, and manipulation | [📖 Docs](../../.github/skills/wagoappjson/SKILL.md) |
| **WagoAppSparkplug** | Eclipse Sparkplug MQTT specification | [📖 Docs](../../.github/skills/wagoappsparkplug/SKILL.md) |
| **WagoAppTOPASS** | TO-PASS web service integration | [📖 Docs](../../.github/skills/wagoapptopass/SKILL.md) |
| **WagoAppPvForecast** | Photovoltaic forecast data from WAGO Cloud | [📖 Docs](../../.github/skills/wagoapppvforecast/SKILL.md) |
| **WagoSysSQL_SQLite** | SQLite database support | [📖 Docs](../../.github/skills/wagosyssql-sqlite/SKILL.md) |

### 🛠️ System & Utilities

| Library | Description | Documentation |
|---------|-------------|---------------|
| **WagoAppTime** | Time/date operations, timezones, elapsed time, timeouts | [📖 Docs](../../.github/skills/wagoapptime/SKILL.md) |
| **WagoAppScheduler** | Time-based scheduling with holiday/special period support | [📖 Docs](../../.github/skills/wagoappscheduler/SKILL.md) |
| **WagoAppEvent** | Event handling and catching system | [📖 Docs](../../.github/skills/wagoappevent/SKILL.md) |
| **WagoAppMem** | Shared memory management for inter-process communication | [📖 Docs](../../.github/skills/wagoappmem/SKILL.md) |
| **WagoAppFileDir** | File and directory operations | [📖 Docs](../../.github/skills/wagoappfiledir/SKILL.md) |
| **WagoAppMath** | Mathematical functions (exponential, etc.) | [📖 Docs](../../.github/skills/wagoappmath/SKILL.md) |
| **WagoAppString** | String manipulation utilities | Documentation unavailable in this checkout |
| **WagoAppWString** | Wide string (Unicode) operations | Documentation unavailable in this checkout |
| **WagoAppProcessorLoad** | CPU load monitoring | [📖 Docs](../../.github/skills/wagoappprocessorload/SKILL.md) |
| **WagoAppRTC** | Real-time clock and GPS-DCF converter support | [📖 Docs](../../.github/skills/wagoapprtc/SKILL.md) |
| **WagoSysTime** | Core time handling and calendar functions | Documentation unavailable in this checkout |
| **WagoSysFileDir** | Low-level file and directory operations | [📖 Docs](../../.github/skills/wagosysfiledir/SKILL.md) |
| **WagoSysString** | Core string manipulation functions | [📖 Docs](../../.github/skills/wagosysstring/SKILL.md) |
| **WagoSysStandard** | Standard system functions and utilities | [📖 Docs](../../.github/skills/wagosysstandard/SKILL.md) |
| **WagoSysPlainMem** | Plain memory operations and data type conversions | [📖 Docs](../../.github/skills/wagosysplainmem/SKILL.md) |
| **WagoSysFifo** | FIFO buffer implementation | [📖 Docs](../../.github/skills/wagosysfifo/SKILL.md) |
| **WagoSysLog** | System logging and message handling | [📖 Docs](../../.github/skills/wagosyslog/SKILL.md) |
| **WagoSysErrorBase** | Error handling and result management | [📖 Docs](../../.github/skills/wagosyserrorbase/SKILL.md) |
| **WagoSysAsync** | Asynchronous operation framework | [📖 Docs](../../.github/skills/wagosysasync/SKILL.md) |

### 💡 Application LED Control

| Library | Description | Documentation |
|---------|-------------|---------------|
| **WagoSysAppLED** | Application LED control with patterns and sequences | Documentation unavailable in this checkout |
| **WagoTypesAppLED** | Application LED control type definitions | [📖 Docs](../../.github/skills/wagotypesappled/SKILL.md) |

### 🖥️ Visualization & User Interface

| Library | Description | Documentation |
|---------|-------------|---------------|
| **WagoVisuIcons** | Standard visualization icons | [📖 Docs](../../.github/skills/wagovisuicons/SKILL.md) |
| **WagoVisuIconsMaterialDesign** | Material Design icons for visualization | [📖 Docs](../../.github/skills/wagovisuiconsmaterialdesign/SKILL.md) |
| **WagoSysVisuStandard** | Standard visualization components | [📖 Docs](../../.github/skills/wagosysvisustandard/SKILL.md) |
| **WagoSysVisuTree** | Tree view visualization components | [📖 Docs](../../.github/skills/wagosysvisutree/SKILL.md) |

### 🔒 Security & DRM

| Library | Description | Documentation |
|---------|-------------|---------------|
| **WagoSysDRM** | Digital Rights Management functionality | [📖 Docs](../../.github/skills/wagosysdrm/SKILL.md) |
| **WagoSysDrmInterface** | DRM interface definitions | [📖 Docs](../../.github/skills/wagosysdrminterface/SKILL.md) |

### 🏭 Solution-Specific Libraries

| Library | Description | Documentation |
|---------|-------------|---------------|
| **WagoSolOppermann** | Oppermann HVAC sensor integration | [📖 Docs](../../.github/skills/wagosoloppermann/SKILL.md) |
| **WagoSolEAP** | EAP room operating units (RBG1) | [📖 Docs](../../.github/skills/wagosoleap/SKILL.md) |
| **WagoSolElsner** | Elsner weather station integration | [📖 Docs](../../.github/skills/wagosolelsner/SKILL.md) |
| **WagoSolHKW** | HKW weather forecast stations | [📖 Docs](../../.github/skills/wagosolhkw/SKILL.md) |
| **WagoSolMennekes** | Mennekes charging point control | [📖 Docs](../../.github/skills/wagosolmennekes/SKILL.md) |
| **WagoAppWeatherForecast** | Weather data from multiple providers | [📖 Docs](../../.github/skills/wagoappweatherforecast/SKILL.md) |
| **WagoAppMail** | SMTP email functionality with attachments | [📖 Docs](../../.github/skills/wagoappmail/SKILL.md) |
| **WagoAppRFIDReader_phg** | PHG RFID reader integration | [📖 Docs](../../.github/skills/wagoapprfidreader-phg/SKILL.md) |
| **WagoSolThies** | Thies weather station integration | [📖 Docs](../../.github/skills/wagosolthies/SKILL.md) |
| **WagoSolThermokon** | Thermokon room automation devices | [📖 Docs](../../.github/skills/wagosolthermokon/SKILL.md) |
| **WagoSolRomutec** | Romutec LED control and communication | [📖 Docs](../../.github/skills/wagosolromutec/SKILL.md) |
| **WagoSolSplusS** | S+S Regeltechnik sensor integration | [📖 Docs](../../.github/skills/wagosolspluss/SKILL.md) |
| **WagoSolSolutionBuilder** | Solution Builder framework components | [📖 Docs](../../.github/skills/wagosolsolutionbuilder/SKILL.md) |

---

## 🚀 Key Features

### 💼 Professional Integration
- ✅ Comprehensive error handling and status reporting
- ✅ Standardized interfaces across all libraries
- ✅ Extensive documentation with usage examples
- ✅ Compatible with WAGO PLC hardware ecosystem

### 🌐 Communication Excellence
- 📡 Multiple protocol support (Modbus, BACnet, HART, EnOcean, KNX/EIB)
- 🔗 Network communication (TCP/UDP, HTTP/HTTPS, FTP/SFTP)
- 📞 Serial communication with various protocols
- 🔒 SSL/TLS encryption support

### 🏢 Building Automation Excellence
- 🏠 **KNX/EIB TP1** - Complete building automation protocol support
- 📊 **Comprehensive DPT Library** - All standard KNX data point types
- 🌡️ **HVAC Control** - Temperature, humidity, air quality monitoring
- 💡 **Lighting Control** - Switching, dimming, scene management
- ⚡ **Energy Management** - Power measurement and monitoring
- 📅 **Time Scheduling** - Calendar and timer functions
- 🚨 **Safety Integration** - Window/door sensors, occupancy detection

### 🏭 Industrial Standards
- ⚙️ Support for major automation protocols
- 📈 Energy management and monitoring
- 🛡️ Safety and diagnostics integration
- ⚡ Real-time data processing capabilities

### 🔧 Hardware Integration
- 🔌 Comprehensive K-Bus module support
- 🗺️ Dynamic I/O mapping capabilities
- 🧩 Module-specific function blocks
- 🌐 Fieldbus connectivity
- 🖥️ Edge computing functionality

---

## 📖 Documentation Structure

Each library documentation includes:

- **📋 Overview** - Library purpose and key features
- **🔧 Core Function Blocks** - Detailed FB descriptions with parameters
- **📝 Data Types** - Enumerations and structures
- **💡 Usage Examples** - Practical implementation samples
- **✅ Best Practices** - Error handling and performance guidelines
- **⚠️ Important Notes** - Hardware compatibility and limitations

---

## 🛠️ Getting Started

1. **🎯 Select Library** - Choose the appropriate library for your application needs
2. **📚 Review Documentation** - Study the function blocks and their capabilities
3. **💻 Study Examples** - Understand implementation through practical samples
4. **✅ Follow Best Practices** - Implement proper error handling and performance optimization
5. **🧪 Test Thoroughly** - Validate in your specific environment

---

## 💡 Best Practices

### ⚠️ Error Handling
```iec
IF fbInstance.xError THEN
    CASE fbInstance.eStatus OF
        // Handle specific error codes
    END_CASE
END_IF
```

### 🎯 Performance Considerations
- ⏱️ Use appropriate polling intervals
- 🛡️ Handle communication errors gracefully
- ⏳ Consider device response times
- 📡 Implement proper telegram throttling for KNX
- 🧪 Test thoroughly in target environment

---

## ⚠️ Important Notes

- 📄 Documentation automatically generated from XML specifications
- 📖 Always refer to official WAGO documentation for complete details
- 🧪 Test thoroughly in your specific application environment
- 🔧 Check library compatibility with your PLC hardware
- 📦 Version requirements may vary between libraries
- 🏗️ KNX/EIB requires proper ETS configuration and group address assignment

---

## 🔧 Hardware Compatibility

These libraries are designed for WAGO PLC systems and require:

- ✅ Compatible WAGO controller (750/752/753 series)
- 🔌 Appropriate I/O modules for specific applications
- 🌐 Proper network and serial interface configuration
- 📡 Required communication modules for protocol-specific libraries
- 🏗️ KNX/EIB TP1 interface module (753-646) for building automation

### 📟 Supported Module Series

| Series | Description | Applications |
|--------|-------------|--------------|
| **750 Series** | Standard I/O modules with K-Bus interface | General purpose I/O, analog/digital |
| **752 Series** | Advanced controller modules | Edge computing, advanced control |
| **753 Series** | Fieldbus coupler and gateway modules | KNX/EIB, Profibus, CAN communication |
| **75x Series** | Generic notation for multiple compatible modules | Cross-platform compatibility |

### 🏗️ KNX/EIB Specific Requirements

| Component | Description | Purpose |
|-----------|-------------|---------|
| **753-646** | KNX/EIB TP1 master module | Building automation communication |
| **ETS Software** | Engineering Tool Software | KNX device configuration and group addressing |
| **KNX Certification** | Device compliance verification | Ensure standard compatibility |
| **Proper Wiring** | TP1 bus topology with termination | Reliable communication |

---

## 🛠️ Tools & Utilities

### 📄 HTML Documentation Merger
```bash
# Merge single library documentation
python3 html_merger.py /path/to/wago/libs -s WagoAppKNX -o output/

# Features:
# ✅ No external dependencies (pure Python)
# ✅ Preserves WAGO formatting
# ✅ Embedded CSS and images
# ✅ Single-file output for easy sharing
```

### 🔍 Library Search & Navigation
- 🏷️ **Category-based organization** - Find libraries by application domain
- 🔗 **Direct documentation links** - Quick access to detailed docs
- 📊 **Comprehensive coverage** - 200+ libraries documented
- 🎯 **Cross-reference support** - Related libraries and dependencies

---

## 🤝 Contributing

We welcome contributions to improve this documentation:

1. **🐛 Report Issues** - Found incorrect information or broken links?
2. **📝 Improve Documentation** - Add examples, clarify descriptions
3. **🔄 Update Libraries** - Keep pace with WAGO releases
4. **🧪 Share Examples** - Real-world implementation patterns

### 📋 Contribution Guidelines
- Follow existing documentation structure
- Include practical examples where possible
- Test all code examples before submission
- Reference official WAGO documentation

---

## 📞 Support & Resources

### 🔗 Official WAGO Resources
- 🌐 **WAGO Website** - [wago.com](https://www.wago.com)
- 📚 **Official Documentation** - WAGO Software Documentation
- 🎓 **Training Materials** - WAGO Academy courses
- 🛠️ **Technical Support** - Official WAGO support channels

### 👥 Community Resources
- 💬 **GitHub Discussions** - Ask questions and share experiences
- 🐛 **Issue Tracker** - Report bugs and request features
- 📖 **Wiki Pages** - Additional tutorials and guides
- 🌟 **Examples Repository** - Real-world implementation examples

---


## 🏆 Acknowledgments

- 🙏 **WAGO Kontakttechnik GmbH** - For creating these comprehensive libraries
- 👥 **WAGO Community** - For feedback and contributions
- 🔧 **Industrial Automation Engineers** - For real-world testing and validation

---

**⭐ Star this repository if you find it useful!**

For detailed information about each library, refer to the individual documentation files linked in the tables above.
