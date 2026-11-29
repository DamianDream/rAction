APP_NAME = rAction
EXT_NAME = rActionFinderExtension
BUILD_DIR = build
APP_BUNDLE = $(BUILD_DIR)/$(APP_NAME).app
EXT_BUNDLE = $(APP_BUNDLE)/Contents/PlugIns/$(EXT_NAME).appex
INSTALL_APP = /Applications/$(APP_NAME).app

SWIFTC = swiftc
ARCH_FLAGS = -target arm64-apple-macosx13.0

.PHONY: all templates build test install clean

all: build

templates:
	python3 scripts/generate_templates.py

build: templates
	rm -rf $(APP_BUNDLE)
	mkdir -p $(APP_BUNDLE)/Contents/MacOS
	mkdir -p $(APP_BUNDLE)/Contents/Resources/Templates
	mkdir -p $(EXT_BUNDLE)/Contents/MacOS
	mkdir -p $(EXT_BUNDLE)/Contents/Resources/Templates

	cp App/Info.plist $(APP_BUNDLE)/Contents/Info.plist
	cp Resources/AppIcon.icns $(APP_BUNDLE)/Contents/Resources/AppIcon.icns
	cp Resources/Templates/* $(APP_BUNDLE)/Contents/Resources/Templates/
	cp Extension/Info.plist $(EXT_BUNDLE)/Contents/Info.plist
	cp Resources/AppIcon.icns $(EXT_BUNDLE)/Contents/Resources/AppIcon.icns
	cp Resources/Templates/* $(EXT_BUNDLE)/Contents/Resources/Templates/

	$(SWIFTC) $(ARCH_FLAGS) -O -module-name $(APP_NAME) \
		-framework Cocoa -framework FinderSync -framework ServiceManagement \
		Shared/SharedConfig.swift App/main.swift \
		-o $(APP_BUNDLE)/Contents/MacOS/$(APP_NAME)

	$(SWIFTC) $(ARCH_FLAGS) -O -application-extension -module-name $(EXT_NAME) \
		-framework Cocoa -framework FinderSync \
		-Xlinker -e -Xlinker _NSExtensionMain \
		Shared/SharedConfig.swift Extension/FinderSync.swift \
		-o $(EXT_BUNDLE)/Contents/MacOS/$(EXT_NAME)

	codesign --force --sign - --entitlements Extension/rActionFinderExtension.entitlements $(EXT_BUNDLE)
	codesign --force --sign - --entitlements App/rAction.entitlements $(APP_BUNDLE)

test:
	mkdir -p $(BUILD_DIR)
	$(SWIFTC) $(ARCH_FLAGS) -parse-as-library \
		Shared/SharedConfig.swift Tests/SharedConfigTests.swift \
		-o $(BUILD_DIR)/SharedConfigTests
	$(BUILD_DIR)/SharedConfigTests

install: build
	rm -rf $(INSTALL_APP)
	cp -R $(APP_BUNDLE) $(INSTALL_APP)
	/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f $(INSTALL_APP)
	pluginkit -a $(INSTALL_APP)/Contents/PlugIns/$(EXT_NAME).appex
	pluginkit -e use -i com.dima.rAction.FinderExtension
	@echo "Installed to $(INSTALL_APP) and registered Finder extension."

clean:
	rm -rf $(BUILD_DIR)
