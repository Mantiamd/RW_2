class CfgPatches {
    class rw_core {
        name = "RW Core";
        author = "RW";
        units[] = {"RW_Core_Module"};
        weapons[] = {};
        requiredVersion = 2.10;
        requiredAddons[] = {"A3_Modules_F", "cba_main"};
    };
};

class CfgFunctions {
    class RW {
        tag = "RW";
        class Core {
            file = "\rw_core\functions";
            class initChatCommand { postInit = 1; };
            class moduleCore {};
            class importLoad {};
            class registerInstruction {};
            class pairsToHashMap {};
            class warn {};
            class exportRequest {};
            class exportReceive {};
        };
    };
};

class RscText;
class RscEdit;

// copyToClipboard is server-only in multiplayer, so admins copy the export from this text box instead.
class RW_Core_ExportDialog {
    idd = 76100;
    movingEnable = 0;

    class controlsBackground {
        class Background: RscText {
            x = "safeZoneX + safeZoneW * 0.2";
            y = "safeZoneY + safeZoneH * 0.2";
            w = "safeZoneW * 0.6";
            h = "safeZoneH * 0.6";
            colorBackground[] = {0, 0, 0, 0.85};
        };
    };

    class controls {
        class Title: RscText {
            text = "RW Core Export - press Ctrl+C to copy, Esc to close";
            x = "safeZoneX + safeZoneW * 0.21";
            y = "safeZoneY + safeZoneH * 0.21";
            w = "safeZoneW * 0.58";
            h = "safeZoneH * 0.04";
        };
        class ExportText: RscEdit {
            idc = 1400;
            style = 16; // ST_MULTI
            lineSpacing = 1;
            canModify = 0;
            maxChars = 100000;
            x = "safeZoneX + safeZoneW * 0.21";
            y = "safeZoneY + safeZoneH * 0.26";
            w = "safeZoneW * 0.58";
            h = "safeZoneH * 0.52";
        };
    };
};

class CfgFactionClasses {
    class NO_CATEGORY;
    class RW_Core: NO_CATEGORY {
        displayName = "RW Core";
    };
};

class CfgVehicles {
    class Logic;
    class Module_F: Logic {
        class AttributesBase {
            class Default;
            class Edit;
            class ModuleDescription;
        };
        class ModuleDescription {
            class AnyBrain;
        };
    };

    class RW_Core_Module: Module_F {
        scope = 2;
        displayName = "Campaign Core";
        category = "RW_Core";
        function = "RW_fnc_moduleCore";
        functionPriority = 1;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            class CampaignId: Edit {
                property = "RW_Core_Module_CampaignId";
                displayName = "Campaign ID";
                tooltip = "Must match campaignId in the rw_import.txt header.";
                typeName = "STRING";
                defaultValue = """""";
            };
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Enables the RW campaign system. Reads rw_import.txt from the mission folder at start; logged-in admins export results with #rwexport.";
        };
    };
};
