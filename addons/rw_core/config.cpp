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
