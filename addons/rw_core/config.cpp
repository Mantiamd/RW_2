// Attribute helpers. The inherited expression stores each value under the attribute class name, which is the variable the
// module functions read. Tooltips and labels avoid commas and apostrophes because they are passed as macro arguments.
#define QUOTE(x) #x
#define RW_N(P,N) P##_##N
// Properties are prefixed with the module class (RW_MODULE, defined around each module) because Eden converts any saved
// attribute whose property matches an engine attribute, such as Formation or Behaviour, into that engine attribute.
#define RW_PROP(N) QUOTE(RW_N(RW_MODULE,N))
#define RW_A_BOOL(N,LABEL,TIP,DEF) class N: Checkbox { property = RW_PROP(N); displayName = QUOTE(LABEL); tooltip = TIP; typeName = "BOOL"; defaultValue = QUOTE(DEF); };
#define RW_A_NUM(N,LABEL,TIP,DEF) class N: Edit { property = RW_PROP(N); displayName = QUOTE(LABEL); tooltip = TIP; typeName = "NUMBER"; defaultValue = QUOTE(DEF); };
#define RW_A_STR(N,LABEL,TIP,DEF) class N: Edit { property = RW_PROP(N); displayName = QUOTE(LABEL); tooltip = TIP; typeName = "STRING"; defaultValue = DEF; };
// Side values are the same lowercase words the import file uses, so both sources parse identically.
#define RW_A_SIDE(N,LABEL,TIP,DEF) class N: Combo { property = RW_PROP(N); displayName = QUOTE(LABEL); tooltip = TIP; typeName = "STRING"; defaultValue = DEF; \
    class Values { class East { name = "OPFOR"; value = "east"; }; class West { name = "BLUFOR"; value = "west"; }; \
    class Independent { name = "Independent"; value = "independent"; }; class Civilian { name = "Civilian"; value = "civilian"; }; }; };

// Section heading. Module attribute categories don't render, so this uses the same title-only control as the
// built-in Eden attribute windows; it stores no value.
#define RW_HEADING(N,TITLE) class N { data = "AttributeSystemSubcategory"; control = "SubCategory"; displayName = QUOTE(TITLE); title = QUOTE(TITLE); description = ""; };

// One AI Tweaks profile slot. P is the variable prefix and PL the name shown in the section headings.
#define RW_AI_SLOT(P,PL,SK,ACC,SHAKE,SPEED,SPOTD,SPOTT,COUR,COMM,GEN,RELOAD,WALK,STAND,ANIM,MINE,NVG) \
    RW_HEADING(RW_N(P,HeadingSkills),PL - Skills) \
    RW_A_BOOL(RW_N(P,SetSkills),Set skills,"Off leaves the unit skills untouched. Values are 0 to 1.",SK) \
    RW_A_NUM(RW_N(P,AimingAccuracy),Aiming accuracy,"",ACC) \
    RW_A_NUM(RW_N(P,AimingShake),Aiming shake,"",SHAKE) \
    RW_A_NUM(RW_N(P,AimingSpeed),Aiming speed,"",SPEED) \
    RW_A_NUM(RW_N(P,SpotDistance),Spot distance,"",SPOTD) \
    RW_A_NUM(RW_N(P,SpotTime),Spot time,"",SPOTT) \
    RW_A_NUM(RW_N(P,Courage),Courage,"",COUR) \
    RW_A_NUM(RW_N(P,Commanding),Commanding,"",COMM) \
    RW_A_NUM(RW_N(P,General),General,"",GEN) \
    RW_A_NUM(RW_N(P,ReloadSpeed),Reload speed,"",RELOAD) \
    RW_HEADING(RW_N(P,HeadingBehavior),PL - Behavior) \
    RW_A_BOOL(RW_N(P,ForceWalk),Force walk,"Units can only walk.",WALK) \
    RW_A_BOOL(RW_N(P,ForceStand),Force stand,"Units stay standing.",STAND) \
    RW_A_NUM(RW_N(P,AnimSpeedCoef),Animation speed,"1 is normal speed.",ANIM) \
    RW_HEADING(RW_N(P,HeadingFeatures),PL - AI Features) \
    RW_A_BOOL(RW_N(P,DisableCover),Disable cover,"",false) \
    RW_A_BOOL(RW_N(P,DisableMineDetection),Disable mine detection,"",MINE) \
    RW_A_BOOL(RW_N(P,DisableNVG),Disable night vision,"",NVG) \
    RW_A_BOOL(RW_N(P,DisableSuppression),Disable suppression,"",false) \
    RW_A_BOOL(RW_N(P,DisableAutoCombat),Disable auto combat,"",false) \
    RW_HEADING(RW_N(P,HeadingEquipment),PL - Equipment) \
    RW_A_STR(RW_N(P,RemoveItems),Items to remove,"Classnames of grenades or items removed from each unit. Separate with commas or new lines.","""""") \
    RW_A_STR(RW_N(P,Flashlight),Flashlight,"Weapon flashlight classname added to each unit. It switches on at night. Leave empty for none.","""""")

class CfgPatches {
    class rw_core {
        name = "RW Core";
        author = "RW";
        units[] = {"RW_Core_Module", "RW_Core_PlayerOptions", "RW_Core_AITweaks", "RW_Core_AreaPatrol", "RW_Core_FootPatrol", "RW_Core_Convoy", "RW_Core_RoadExport", "RW_Core_FlatArea", "RW_Core_WaterExport", "RW_Core_WaterwayAmbience"};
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
            class getSettings {};
            class parseList {};
            class readSettings {};
            class setResult {};
            class posToGrid {};
            class gridToPos {};
            class simplifyPath {};
            class spawnScheduler {};
        };
        class PlayerOptions {
            file = "\rw_core\functions";
            class modulePlayerOptions {};
            class initPlayerOptions { postInit = 1; };
            class poViewLimits {};
            class poTraits {};
            class poFaces {};
            class poRations {};
            class poPainSounds {};
            class poBodyBags {};
            class poNotebook {};
        };
        class AITweaks {
            file = "\rw_core\functions";
            class moduleAITweaks {};
            class initAITweaks { postInit = 1; };
            class aiParseProfile {};
            class aiConfigureUnit {};
            class aiFlashlights {};
        };
        class Contacts {
            file = "\rw_core\functions";
            class trackContacts {};
            class recordContact {};
        };
        class AreaPatrol {
            file = "\rw_core\functions";
            class moduleAreaPatrol {};
            class initAreaPatrol { preInit = 1; };
            class apInstruction {};
            class apParseSettings {};
            class apCreate {};
            class apSpawn {};
            class apReport {};
        };
        class RoadNetwork {
            file = "\rw_core\functions";
            class rnInfo {};
            class rnNeighbors {};
            class rnSnap {};
            class rnRoute {};
            class rnPoints {};
            class rnEdgeEntries {};
            class rnParseTypes {};
            class rnDrawPath {};
        };
        class RoadExport {
            file = "\rw_core\functions";
            class moduleRoadExport {};
            class rnExportBuild {};
        };
        class FootPatrol {
            file = "\rw_core\functions";
            class moduleFootPatrol {};
            class initFootPatrol { preInit = 1; };
            class fpInstruction {};
            class fpParseSettings {};
            class fpRoute {};
            class fpCreate {};
            class fpSpawn {};
            class fpReport {};
        };
        class Convoy {
            file = "\rw_core\functions";
            class moduleConvoy {};
            class initConvoy { preInit = 1; };
            class cvInstruction {};
            class cvParseSettings {};
            class cvRoute {};
            class cvCreate {};
            class cvSpawn {};
            class cvMonitor {};
            class cvReport {};
        };
        class FlatArea {
            file = "\rw_core\functions";
            class moduleFlatArea {};
            class faCheck {};
            class faSearch {};
            class faScan {};
            class faDraw {};
        };
        class WaterExport {
            file = "\rw_core\functions";
            class moduleWaterExport {};
            class wnProbe {};
            class wnSample {};
            class wnNeighbours {};
            class wnClearance {};
            class wnSkeleton {};
            class wnExportBuild {};
        };
        class WaterwayAmbience {
            file = "\rw_core\functions";
            class moduleWaterwayAmbience {};
            class initWaterwayAmbience { preInit = 1; };
            class waInstruction {};
            class waParseSettings {};
            class waCreate {};
            class waSpawn {};
            class waMove {};
            class waMonitor {};
            class waReport {};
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
    class RW_Indexing: NO_CATEGORY {
        displayName = "RW Indexing";
    };
    class RW_Systems: NO_CATEGORY {
        displayName = "RW Systems";
    };
    class RW_Ambience: NO_CATEGORY {
        displayName = "RW Ambience";
    };
};

class CfgVehicles {
    class Logic;
    class Module_F: Logic {
        class AttributesBase {
            class Default;
            class Edit;
            class Checkbox;
            class Combo;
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
                expression = "_this setVariable ['CampaignId', _value, true];";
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

#define RW_MODULE RW_Core_PlayerOptions
    class RW_Core_PlayerOptions: Module_F {
        scope = 2;
        displayName = "Player Options";
        category = "RW_Core";
        function = "RW_fnc_modulePlayerOptions";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGraphics,Graphics)
            RW_A_BOOL(GammaEnabled,Limit gamma,"Black out the screen while gamma or brightness is above the maximum.",true)
            RW_A_NUM(GammaMax,Maximum gamma,"",1.05)
            RW_A_BOOL(TerrainGridEnabled,Lock terrain grid,"Keep every player terrain detail at the value below.",true)
            RW_A_NUM(TerrainGrid,Terrain grid,"Lower values show more grass. 3.125 is the highest detail.",3.125)
            RW_A_BOOL(ViewDistanceEnabled,Limit view distance,"Players whose unit class is in the exempt list below are not limited.",true)
            RW_A_NUM(ViewDistanceMax,Maximum view distance,"",8000)
            RW_A_NUM(ObjectViewDistanceMax,Maximum object view distance,"",8000)
            RW_A_STR(ViewDistanceExempt,View distance exempt units,"Unit classnames not limited by the view distance maximums. Separate with commas or new lines.","""""")
            RW_HEADING(HeadingTraits,Player Traits)
            RW_A_BOOL(TraitsEnabled,Set player traits,"Set how easily AI see and hear players.",true)
            RW_A_NUM(CamouflageCoef,Camouflage,"Lower is harder for AI to see. 1 is the game default.",0.6)
            RW_A_NUM(AudibleCoef,Audibility,"Lower is harder for AI to hear. 1 is the game default.",0.6)
            RW_A_NUM(OverrideCamouflageCoef,Override camouflage,"Camouflage for the override units below.",0.6)
            RW_A_NUM(OverrideAudibleCoef,Override audibility,"Audibility for the override units below.",0.6)
            RW_A_STR(TraitOverrideUnits,Trait override units,"Unit classnames that use the override values instead. Separate with commas or new lines.","""""")
            RW_HEADING(HeadingFaces,Forced Faces)
            RW_A_BOOL(ForcedFacesEnabled,Force faces,"Players in the forced face units get a face from the face list.",false)
            RW_A_NUM(FaceCheckInterval,Face check interval,"Seconds between checks that re-apply a forced face.",300)
            RW_A_STR(ForcedFaceUnits,Forced face units,"Unit classnames that get a forced face. Separate with commas or new lines.","""""")
            RW_A_STR(ForcedFaces,Forced faces,"Face classnames to pick from. Separate with commas or new lines.","""""")
            RW_HEADING(HeadingACE,ACE)
            RW_A_BOOL(RationsExemptEnabled,Rations exemption,"Players in the exempt units do not get hungry or thirsty. Requires ACE Field Rations.",false)
            RW_A_STR(RationsExemptUnits,Rations exempt units,"Unit classnames exempt from hunger and thirst. Separate with commas or new lines.","""""")
            RW_A_BOOL(LimitPainSounds,Mute pain moans,"Mutes player ACE Medical moaning. Hit sounds still play.",true)
            RW_A_BOOL(CarryBodyBags,Carry body bags,"Lets players drag and carry ACE body bags.",true)
            RW_HEADING(HeadingNotebook,Notebook)
            RW_A_BOOL(NotebookGiveAll,Give notebook,"Give every player the notebook item. It is given again after respawn.",false)
            RW_A_STR(NotebookItem,Notebook item,"","""acex_intelitems_notepad""")
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Player restrictions and quality-of-life settings, applied on each player machine. Configure everything here. If rw_import.txt has a playerOptions section, it replaces all of these values; keys it leaves out use the built-in defaults.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_AITweaks
    class RW_Core_AITweaks: Module_F {
        scope = 2;
        displayName = "AI Tweaks";
        category = "RW_Core";
        function = "RW_fnc_moduleAITweaks";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            class TargetSide: Combo {
                property = RW_PROP(TargetSide);
                displayName = "Target side";
                tooltip = "Place one module per side. If rw_import.txt has an entry for this side in its aiTweaks section, it replaces all three profile slots.";
                typeName = "NUMBER";
                defaultValue = "0";
                class Values {
                    class East { name = "OPFOR"; value = 0; };
                    class West { name = "BLUFOR"; value = 1; };
                    class Independent { name = "Independent"; value = 2; };
                    class Civilian { name = "Civilian"; value = 3; };
                };
            };
            RW_A_BOOL(Debug,Debug logging,"Log each configured unit and its profile to the RPT of the machine that owns it.",false)

            // Default applies to every unit of the side that is not matched by another slot.
            RW_HEADING(HeadingDefault,Default Profile)
            RW_A_BOOL(Default_Enabled,Enabled,"Apply this profile to units not matched by another slot.",true)
            RW_AI_SLOT(Default,Default,true,0.1,0.1,0.1,0.1,0.1,1,1,0.1,0.3,true,true,1.5,true,true)

            RW_HEADING(HeadingSlot2,Slot 2 Profile)
            RW_A_BOOL(Slot2_Enabled,Enabled,"Apply this profile to the unit classes listed below.",false)
            RW_A_STR(Slot2_Name,Name,"Used in log messages. Do not call it default.","""Elite""")
            RW_A_STR(Slot2_Classnames,Unit classnames,"Unit classnames that use this profile. Separate with commas or new lines.","""""")
            RW_AI_SLOT(Slot2,Slot 2,true,0.4,0.3,0.4,0.5,0.4,1,0.8,0.4,0.5,false,false,1,true,false)

            RW_HEADING(HeadingSlot3,Slot 3 Profile)
            RW_A_BOOL(Slot3_Enabled,Enabled,"Apply this profile to the unit classes listed below.",false)
            RW_A_STR(Slot3_Name,Name,"Used in log messages. Do not call it default.","""AA""")
            RW_A_STR(Slot3_Classnames,Unit classnames,"Unit classnames that use this profile. Separate with commas or new lines.","""""")
            RW_AI_SLOT(Slot3,Slot 3,true,0.6,0.1,0.6,0.9,0.8,1,0.7,0.1,0.3,false,false,1,true,false)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Applies skill profiles to AI of the target side, on the server and headless clients. Configure up to three profiles here. If rw_import.txt has an aiTweaks entry for the side, it replaces all three.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_AreaPatrol
    class RW_Core_AreaPatrol: Module_F {
        scope = 2;
        displayName = "Area Patrol";
        category = "RW_Systems";
        function = "RW_fnc_moduleAreaPatrol";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(PatrolId,ID,"Names this patrol in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_SIDE(TargetSide,Patrol side,"Side of the spawned patrol.","""east""")
            RW_A_BOOL(Debug,Debug logging,"Log the trigger and spawn to the server RPT.",false)

            RW_HEADING(HeadingUnits,Units)
            RW_A_STR(UnitClassnames,Unit classnames,"Infantry classnames. The first one always leads the group; the rest are picked at random. Separate with commas or new lines.","""""")
            RW_A_NUM(MinGroupSize,Minimum group size,"",3)
            RW_A_NUM(MaxGroupSize,Maximum group size,"",6)

            RW_HEADING(HeadingPatrol,Patrol)
            RW_A_NUM(PatrolRadius,Patrol radius,"Meters from the module to the patrol waypoints.",300)
            RW_A_NUM(WaypointCount,Waypoint count,"Waypoints spaced around the patrol circle. The route loops.",4)
            RW_A_NUM(WaypointPauseMin,Minimum waypoint pause,"Seconds.",15)
            RW_A_NUM(WaypointPauseMax,Maximum waypoint pause,"Seconds.",45)
            class Behaviour: Combo {
                property = RW_PROP(Behaviour);
                displayName = "Behaviour";
                tooltip = "";
                typeName = "STRING";
                defaultValue = """SAFE""";
                class Values {
                    class Careless { name = "Careless"; value = "CARELESS"; };
                    class Safe { name = "Safe"; value = "SAFE"; };
                    class Aware { name = "Aware"; value = "AWARE"; };
                    class Combat { name = "Combat"; value = "COMBAT"; };
                    class Stealth { name = "Stealth"; value = "STEALTH"; };
                };
            };
            class SpeedMode: Combo {
                property = RW_PROP(SpeedMode);
                displayName = "Speed";
                tooltip = "";
                typeName = "STRING";
                defaultValue = """LIMITED""";
                class Values {
                    class Limited { name = "Limited"; value = "LIMITED"; };
                    class Normal { name = "Normal"; value = "NORMAL"; };
                    class Full { name = "Full"; value = "FULL"; };
                };
            };
            class CombatMode: Combo {
                property = RW_PROP(CombatMode);
                displayName = "Combat mode";
                tooltip = "";
                typeName = "STRING";
                defaultValue = """YELLOW""";
                class Values {
                    class Blue { name = "Never fire"; value = "BLUE"; };
                    class Green { name = "Hold fire"; value = "GREEN"; };
                    class White { name = "Hold fire - engage at will"; value = "WHITE"; };
                    class Yellow { name = "Fire at will"; value = "YELLOW"; };
                    class Red { name = "Fire at will - engage at will"; value = "RED"; };
                };
            };
            class Formation: Combo {
                property = RW_PROP(Formation);
                displayName = "Formation";
                tooltip = "";
                typeName = "STRING";
                defaultValue = """STAG COLUMN""";
                class Values {
                    class Column { name = "Column"; value = "COLUMN"; };
                    class StagColumn { name = "Staggered column"; value = "STAG COLUMN"; };
                    class Wedge { name = "Wedge"; value = "WEDGE"; };
                    class EchLeft { name = "Echelon left"; value = "ECH LEFT"; };
                    class EchRight { name = "Echelon right"; value = "ECH RIGHT"; };
                    class Vee { name = "Vee"; value = "VEE"; };
                    class Line { name = "Line"; value = "LINE"; };
                    class File { name = "File"; value = "FILE"; };
                    class Diamond { name = "Diamond"; value = "DIAMOND"; };
                };
            };

            RW_HEADING(HeadingTrigger,Trigger)
            RW_A_SIDE(TriggerSide,Trigger side,"The patrol spawns when this side enters the trigger. This side is also the enemy that the patrol detects and whose kills it counts.","""west""")
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters.",500)
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Keeps aircraft from triggering the spawn.",20)

            RW_HEADING(HeadingDetection,Detection)
            RW_A_NUM(DetectionThreshold,Detection threshold,"The patrol counts as having detected the enemy once it knows about one this well. The scale is 0 to 4; higher needs a clearer sighting.",1.5)
            RW_A_BOOL(DetectAI,Detect AI,"Off detects only players of the trigger side. On also detects their AI units. On costs more performance.",false)

            RW_HEADING(HeadingPerformance,Performance)
            RW_A_BOOL(DynamicSimulation,Use dynamic simulation,"Freeze the patrol while no player is near. The distance is the Dynamic Simulation setting in the Eden scenario attributes.",true)
            RW_A_BOOL(LambsReinforce,LAMBS reinforce,"Lets LAMBS Danger send this group to help nearby friendly groups in contact.",true)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Spawns a patrol at this module's position when the trigger side comes near, and reports in the export whether it detected the enemy, how many it lost and killed, and the grids of its latest contacts. Patrols can also be created from rw_import.txt with areaPatrol instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_FootPatrol
    class RW_Core_FootPatrol: Module_F {
        scope = 2;
        displayName = "Foot Patrol";
        category = "RW_Systems";
        function = "RW_fnc_moduleFootPatrol";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(PatrolId,ID,"Names this patrol in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_SIDE(TargetSide,Patrol side,"Side of the spawned patrol.","""east""")
            RW_A_BOOL(Debug,Debug logging,"Log the route and spawns to the server RPT and draw the route on the map in single player or a hosted session.",false)

            RW_HEADING(HeadingUnits,Units)
            RW_A_STR(UnitClassnames,Unit classnames,"Infantry classnames. The first one always leads the group; the rest are picked at random. Separate with commas or new lines.","""""")
            RW_A_NUM(MinGroupSize,Minimum group size,"",3)
            RW_A_NUM(MaxGroupSize,Maximum group size,"",6)

            RW_HEADING(HeadingRoute,Route)
            class RouteMode: Combo {
                property = RW_PROP(RouteMode);
                displayName = "Route mode";
                tooltip = "Out and back walks to the end of the trail and retraces its steps. Loop returns to the start by a different trail; without one it walks out and back.";
                typeName = "STRING";
                defaultValue = """outAndBack""";
                class Values {
                    class OutAndBack { name = "Out and back"; value = "outAndBack"; };
                    class Loop { name = "Loop"; value = "loop"; };
                };
            };
            RW_A_STR(RouteTypes,Route types,"Road types the patrol may walk: trail track road mainroad hidden. Hidden roads are not drawn on the map. Separate with spaces or new lines.","""trail track hidden""")
            RW_A_NUM(MaxRouteLength,Maximum route length,"Meters of trail in the route.",1500)
            RW_A_NUM(SnapRadius,Search radius,"Meters from the module to look for a trail.",100)
            RW_A_NUM(WaypointSpacing,Waypoint spacing,"Meters between waypoints on straight trail. Closer waypoints keep the patrol on the trail.",40)
            RW_A_NUM(CompletionRadius,Waypoint radius,"Meters. Small values keep the patrol from cutting corners.",8)
            RW_A_NUM(EndPauseMin,Minimum end pause,"Seconds the patrol waits at each end of the route.",15)
            RW_A_NUM(EndPauseMax,Maximum end pause,"Seconds.",45)
            class Behaviour: Combo {
                property = RW_PROP(Behaviour);
                displayName = "Behaviour";
                tooltip = "";
                typeName = "STRING";
                defaultValue = """SAFE""";
                class Values {
                    class Careless { name = "Careless"; value = "CARELESS"; };
                    class Safe { name = "Safe"; value = "SAFE"; };
                    class Aware { name = "Aware"; value = "AWARE"; };
                    class Combat { name = "Combat"; value = "COMBAT"; };
                    class Stealth { name = "Stealth"; value = "STEALTH"; };
                };
            };
            class SpeedMode: Combo {
                property = RW_PROP(SpeedMode);
                displayName = "Speed";
                tooltip = "";
                typeName = "STRING";
                defaultValue = """LIMITED""";
                class Values {
                    class Limited { name = "Limited"; value = "LIMITED"; };
                    class Normal { name = "Normal"; value = "NORMAL"; };
                    class Full { name = "Full"; value = "FULL"; };
                };
            };
            class CombatMode: Combo {
                property = RW_PROP(CombatMode);
                displayName = "Combat mode";
                tooltip = "";
                typeName = "STRING";
                defaultValue = """YELLOW""";
                class Values {
                    class Blue { name = "Never fire"; value = "BLUE"; };
                    class Green { name = "Hold fire"; value = "GREEN"; };
                    class White { name = "Hold fire - engage at will"; value = "WHITE"; };
                    class Yellow { name = "Fire at will"; value = "YELLOW"; };
                    class Red { name = "Fire at will - engage at will"; value = "RED"; };
                };
            };
            class Formation: Combo {
                property = RW_PROP(Formation);
                displayName = "Formation";
                tooltip = "File keeps the group in single file on narrow trails.";
                typeName = "STRING";
                defaultValue = """FILE""";
                class Values {
                    class Column { name = "Column"; value = "COLUMN"; };
                    class StagColumn { name = "Staggered column"; value = "STAG COLUMN"; };
                    class Wedge { name = "Wedge"; value = "WEDGE"; };
                    class EchLeft { name = "Echelon left"; value = "ECH LEFT"; };
                    class EchRight { name = "Echelon right"; value = "ECH RIGHT"; };
                    class Vee { name = "Vee"; value = "VEE"; };
                    class Line { name = "Line"; value = "LINE"; };
                    class File { name = "File"; value = "FILE"; };
                    class Diamond { name = "Diamond"; value = "DIAMOND"; };
                };
            };

            RW_HEADING(HeadingSpawn,Spawning)
            class SpawnMode: Combo {
                property = RW_PROP(SpawnMode);
                displayName = "Spawn mode";
                tooltip = "Trigger spawns when the trigger side comes near the module. Timer spawns after the spawn delay.";
                typeName = "STRING";
                defaultValue = """trigger""";
                class Values {
                    class Trigger { name = "Trigger"; value = "trigger"; };
                    class Timer { name = "Timer"; value = "timer"; };
                };
            };
            RW_A_SIDE(TriggerSide,Trigger side,"The patrol spawns when this side enters the trigger. This side is also the enemy that the patrol detects and whose kills it counts.","""west""")
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters.",500)
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Keeps aircraft from triggering the spawn.",20)
            RW_A_NUM(SpawnDelay,Spawn delay,"Seconds after mission start before a timer patrol spawns.",0)
            RW_A_BOOL(Repeat,Repeat,"Keep spawning new patrols. Each waits until fewer than the maximum are alive and then the repeat interval. In trigger mode the trigger is armed again.",false)
            RW_A_NUM(RepeatInterval,Repeat interval,"Seconds.",600)
            RW_A_NUM(MaxActive,Maximum alive,"Patrols from this module alive at the same time.",1)

            RW_HEADING(HeadingDetection,Detection)
            RW_A_NUM(DetectionThreshold,Detection threshold,"The patrol counts as having detected the enemy once it knows about one this well. The scale is 0 to 4; higher needs a clearer sighting.",1.5)
            RW_A_BOOL(DetectAI,Detect AI,"Off detects only players of the trigger side. On also detects their AI units. On costs more performance.",false)

            RW_HEADING(HeadingPerformance,Performance)
            RW_A_BOOL(DynamicSimulation,Use dynamic simulation,"Freeze the patrol while no player is near. The distance is the Dynamic Simulation setting in the Eden scenario attributes.",true)
            RW_A_BOOL(LambsReinforce,LAMBS reinforce,"Lets LAMBS Danger send this group to help nearby friendly groups in contact.",true)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Spawns a patrol that walks the trail nearest to this module, either out and back or around a loop, and reports in the export whether it detected the enemy, how many it lost and killed, and the grids of its latest contacts. Patrols can also be created from rw_import.txt with footPatrol instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_Convoy
    class RW_Core_Convoy: Module_F {
        scope = 2;
        displayName = "Convoy";
        category = "RW_Systems";
        function = "RW_fnc_moduleConvoy";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(ConvoyId,ID,"Names this convoy in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_SIDE(TargetSide,Convoy side,"Side of the spawned convoy.","""east""")
            RW_A_BOOL(Debug,Debug logging,"Log the route and spawns to the server RPT and draw the route on the map in single player or a hosted session.",false)

            RW_HEADING(HeadingVehicles,Vehicles)
            RW_A_STR(VehicleClassnames,Vehicle classnames,"Land vehicle classnames in convoy order. The first one leads. Separate with commas or new lines.","""""")
            RW_A_NUM(VehicleSpacing,Vehicle spacing,"Meters between vehicles.",40)

            RW_HEADING(HeadingCrew,Crew and cargo)
            RW_A_STR(CrewClassname,Crew classname,"Infantry class for every driver and gunner and commander. Empty uses the default crew of each vehicle.","""""")
            RW_A_STR(PassengerClassnames,Passenger classnames,"Infantry classes picked at random to fill every passenger seat. Each vehicle's passengers are their own group. Empty spawns no passengers. Full troop trucks add a lot of AI. Separate with commas or new lines.","""""")
            RW_A_STR(CargoItems,Cargo items,"Item or weapon or magazine or backpack classnames. Each is placed once in a random vehicle of the convoy. When any are listed the default inventory of every vehicle is removed. Separate with commas or new lines.","""""")

            RW_HEADING(HeadingRoute,Route)
            RW_A_STR(StartGrid,Start,"Empty starts on the road nearest this module. edge starts at the map edge road nearest this module. Or a marker name or an 8-digit grid.","""""")
            RW_A_STR(PoiGrid,Points of interest,"Optional marker names or 8-digit grids the convoy stops at on the way in the order listed. Separate with commas or new lines.","""""")
            RW_A_NUM(PoiHalt,Point of interest halt,"Seconds the convoy stops at each point of interest.",60)
            RW_A_STR(EndGrid,End,"edge ends at a map edge road far from the start. Or a marker name or an 8-digit grid. The convoy is deleted at the end.","""edge""")
            RW_A_STR(RouteTypes,Route types,"Road types the convoy may drive: mainroad road track trail hidden. Hidden roads are not drawn on the map. Separate with spaces or new lines.","""mainroad road track hidden""")
            RW_A_NUM(SnapRadius,Search radius,"Meters from the start and each point of interest and the end to look for a road.",200)
            class Behaviour: Combo {
                property = RW_PROP(Behaviour);
                displayName = "Behaviour";
                tooltip = "";
                typeName = "STRING";
                defaultValue = """SAFE""";
                class Values {
                    class Careless { name = "Careless"; value = "CARELESS"; };
                    class Safe { name = "Safe"; value = "SAFE"; };
                    class Aware { name = "Aware"; value = "AWARE"; };
                    class Combat { name = "Combat"; value = "COMBAT"; };
                    class Stealth { name = "Stealth"; value = "STEALTH"; };
                };
            };
            class SpeedMode: Combo {
                property = RW_PROP(SpeedMode);
                displayName = "Speed";
                tooltip = "";
                typeName = "STRING";
                defaultValue = """LIMITED""";
                class Values {
                    class Limited { name = "Limited"; value = "LIMITED"; };
                    class Normal { name = "Normal"; value = "NORMAL"; };
                    class Full { name = "Full"; value = "FULL"; };
                };
            };
            class CombatMode: Combo {
                property = RW_PROP(CombatMode);
                displayName = "Combat mode";
                tooltip = "";
                typeName = "STRING";
                defaultValue = """YELLOW""";
                class Values {
                    class Blue { name = "Never fire"; value = "BLUE"; };
                    class Green { name = "Hold fire"; value = "GREEN"; };
                    class White { name = "Hold fire - engage at will"; value = "WHITE"; };
                    class Yellow { name = "Fire at will"; value = "YELLOW"; };
                    class Red { name = "Fire at will - engage at will"; value = "RED"; };
                };
            };

            RW_HEADING(HeadingSpawn,Spawning)
            class SpawnMode: Combo {
                property = RW_PROP(SpawnMode);
                displayName = "Spawn mode";
                tooltip = "Trigger spawns when the trigger side comes near the module. Timer spawns after the spawn delay.";
                typeName = "STRING";
                defaultValue = """trigger""";
                class Values {
                    class Trigger { name = "Trigger"; value = "trigger"; };
                    class Timer { name = "Timer"; value = "timer"; };
                };
            };
            RW_A_SIDE(TriggerSide,Trigger side,"The convoy spawns when this side enters the trigger. The convoy is not deleted at its end while players of this side are near.","""west""")
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters.",1000)
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Keeps aircraft from triggering the spawn.",20)
            RW_A_NUM(SpawnDelay,Spawn delay,"Seconds after mission start before a timer convoy spawns.",0)
            RW_A_BOOL(Repeat,Repeat,"Keep spawning new convoys. Each waits until fewer than the maximum are alive and then the repeat interval. In trigger mode the trigger is armed again.",false)
            RW_A_NUM(RepeatInterval,Repeat interval,"Seconds.",900)
            RW_A_NUM(MaxActive,Maximum alive,"Convoys from this module alive at the same time.",1)

            RW_HEADING(HeadingEnd,End)
            RW_A_NUM(DeleteSafeDistance,Delete distance,"Meters. A convoy at its end is deleted only once no player of the trigger side is this close.",500)

            RW_HEADING(HeadingDetection,Detection)
            RW_A_NUM(DetectionThreshold,Detection threshold,"The convoy counts as having detected the enemy once it knows about one this well. The scale is 0 to 4; higher needs a clearer sighting. The enemy is the trigger side.",1.5)
            RW_A_BOOL(DetectAI,Detect AI,"Off detects only players of the trigger side. On also detects their AI units. On costs more performance.",false)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Spawns a convoy that drives a planned road route from its start through an optional point of interest to its end, where it is deleted. Reports arrivals, losses, enemy kills and the grids of its latest contacts in the export. Convoys can also be created from rw_import.txt with convoy instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_RoadExport
    class RW_Core_RoadExport: Module_F {
        scope = 2;
        displayName = "Road Network Export";
        category = "RW_Indexing";
        function = "RW_fnc_moduleRoadExport";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_A_STR(ExportTypes,Road types,"Road types to export: trail track road mainroad hidden. Hidden roads are drivable but not drawn on the map. Separate with spaces or new lines.","""trail track road mainroad hidden""")
            RW_A_NUM(SimplifyTolerance,Simplify tolerance,"Meters a line may bend before a point is kept. Higher values make a smaller export.",5)
            RW_A_BOOL(DebugMarkers,Draw on map,"Draw the exported lines on the map. Slow on large maps.",false)
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Developer tool. At mission start scans every road and trail on the map and copies the network to the clipboard for the mission planning app. Single player or a hosted session only. Remove it from real missions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_FlatArea
    class RW_Core_FlatArea: Module_F {
        scope = 2;
        displayName = "Flat Area Tool";
        category = "RW_Indexing";
        function = "RW_fnc_moduleFlatArea";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            class Mode: Combo {
                property = RW_PROP(Mode);
                displayName = "Mode";
                tooltip = "Check tests the module position. Search finds the flattest spot near the module. Scan tests the whole map and copies the passing sites to the clipboard; single player or a hosted session only.";
                typeName = "STRING";
                defaultValue = """check""";
                class Values {
                    class Check { name = "Check here"; value = "check"; };
                    class Search { name = "Search near"; value = "search"; };
                    class Scan { name = "Map scan"; value = "scan"; };
                };
            };
            RW_A_BOOL(DrawMarkers,Draw on map,"Draw the tested circles on the map. Green passed. Red failed on height or slope. Blue failed on water. Orange failed on a road. Slow for a map scan.",true)

            RW_HEADING(HeadingCriteria,Flatness)
            RW_A_NUM(MaxHeightDiff,Maximum height difference,"Meters between the highest and lowest ground inside the circle.",0.5)
            RW_A_NUM(MaxSlope,Maximum slope,"Degrees. 0 skips the slope test.",8)

            RW_HEADING(HeadingSearch,Check and Search)
            RW_A_NUM(Radius,Radius,"Meters. Size of the flat circle to look for.",20)
            RW_A_NUM(SearchRadius,Search radius,"Meters from the module to look for a flat spot.",300)
            RW_A_NUM(SearchStep,Search step,"Meters between tested spots.",10)

            RW_HEADING(HeadingScan,Map Scan)
            RW_A_STR(ScanRadii,Scan radii,"Circle sizes in meters to test at each spot. Each site records the largest that passed. Separate with commas or spaces.","""15 25 40""")
            RW_A_NUM(ScanStep,Scan step,"Meters between tested spots. Smaller is much slower.",50)
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Developer tool. Tests whether ground is flat enough for a composition: the height difference and slope inside a circle, with no water or road in it. Trees and buildings are ignored. Remove it from real missions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_WaterExport
    class RW_Core_WaterExport: Module_F {
        scope = 2;
        displayName = "Water Network Export";
        category = "RW_Indexing";
        function = "RW_fnc_moduleWaterExport";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            class Mode: Combo {
                property = RW_PROP(Mode);
                displayName = "Mode";
                tooltip = "Probe reports how the terrain represents water at the module and lists nearby objects in the RPT log. Map scan finds every waterway and copies the network to the clipboard; single player or a hosted session only.";
                typeName = "STRING";
                defaultValue = """probe""";
                class Values {
                    class Probe { name = "Probe here"; value = "probe"; };
                    class Scan { name = "Map scan"; value = "scan"; };
                };
            };
            RW_A_BOOL(DrawMarkers,Draw on map,"Draw the exported centerlines on the map. Red under 10 m wide. Orange under 25 m. Blue wider. Slow on large maps.",false)

            RW_HEADING(HeadingScan,Map Scan)
            RW_A_NUM(MinWaterDepth,Minimum water depth,"Meters below sea level for ground to count as water. Keeps flooded paddies and mudflats out of the network.",0.3)
            RW_A_NUM(ScanStep,Scan step,"Meters between sampled spots. 0 uses the terrain heightmap resolution. Larger is faster but misses narrow channels.",0)
            RW_A_NUM(SimplifyTolerance,Simplify tolerance,"Meters a line may bend before a point is kept. Narrow channels keep tighter points automatically.",5)
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Developer tool. Probes how the terrain represents water at the module or scans every sea-level waterway on the map and copies the centerline network with width and depth to the clipboard for the mission planning app. Remove it from real missions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_WaterwayAmbience
    class RW_Core_WaterwayAmbience: Module_F {
        scope = 2;
        displayName = "Waterway Ambience";
        category = "RW_Ambience";
        function = "RW_fnc_moduleWaterwayAmbience";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(LaneId,ID,"Names this lane in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_BOOL(Debug,Debug logging,"Log the route and spawns to the server RPT and draw the route on the map in single player or a hosted session.",false)

            RW_HEADING(HeadingBoats,Boats)
            RW_A_STR(BoatClassnames,Boat classnames,"Boat classnames picked at random for each spawn. Separate with commas or new lines.","""C_Boat_Civil_01_F""")
            RW_A_STR(CrewClassnames,Crew classnames,"Civilian classes picked at random for the driver. Empty uses the default crew of each boat. Separate with commas or new lines.","""C_man_1""")
            RW_A_NUM(BoatSpeed,Boat speed,"km/h. Boats flee at 1.4 times this speed once shot at.",22)

            RW_HEADING(HeadingRoute,Route)
            RW_A_STR(WaypointGrids,Waypoints,"Marker names or 8-digit grids in travel order. The module position is the start. Points not on water are moved to the nearest water. Separate with commas or new lines.","""""")
            class RouteMode: Combo {
                property = RW_PROP(RouteMode);
                displayName = "Route mode";
                tooltip = "One way stops at the last waypoint and is deleted once no players are near. Loop returns to the start and repeats; the last waypoint must have open water back to the start.";
                typeName = "STRING";
                defaultValue = """oneWay""";
                class Values {
                    class OneWay { name = "One way"; value = "oneWay"; };
                    class Loop { name = "Loop"; value = "loop"; };
                };
            };
            RW_A_STR(HaltWaypoints,Stop waypoints,"Numbers of the waypoints where boats stop. 1 is the first waypoint after the start. Separate with commas or spaces.","""""")
            RW_A_NUM(HaltMin,Minimum stop,"Seconds.",30)
            RW_A_NUM(HaltMax,Maximum stop,"Seconds.",90)
            RW_A_NUM(ArrivalRadius,Waypoint radius,"Meters. Keep it smaller than the gap between waypoints.",10)
            RW_A_NUM(WaterSnapRadius,Water search radius,"Meters to look for water around a waypoint that is on land.",25)

            RW_HEADING(HeadingSpawn,Spawning)
            class SpawnMode: Combo {
                property = RW_PROP(SpawnMode);
                displayName = "Spawn mode";
                tooltip = "Trigger spawns when the trigger side comes near the module. Timer spawns after the spawn delay.";
                typeName = "STRING";
                defaultValue = """trigger""";
                class Values {
                    class Trigger { name = "Trigger"; value = "trigger"; };
                    class Timer { name = "Timer"; value = "timer"; };
                };
            };
            RW_A_SIDE(TriggerSide,Trigger side,"Boats spawn when this side enters the trigger. Boats are not deleted while players of this side are near.","""west""")
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters.",1500)
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Keeps aircraft from triggering the spawn.",20)
            RW_A_NUM(SpawnDelay,Spawn delay,"Seconds after mission start before the first timer boat spawns.",0)
            RW_A_BOOL(Repeat,Repeat,"Keep spawning boats. Each waits until fewer than the maximum are alive and then the repeat interval. In trigger mode the trigger is armed again.",true)
            RW_A_NUM(RepeatInterval,Repeat interval,"Seconds.",300)
            RW_A_NUM(MaxActive,Maximum alive,"Boats from this lane alive at the same time.",2)
            RW_A_NUM(MinSpawnDistance,Minimum spawn distance,"Meters. A boat does not spawn while a player is this close to the start.",300)

            RW_HEADING(HeadingEnd,End)
            RW_A_NUM(DeleteSafeDistance,Delete distance,"Meters. A finished or stuck or wrecked boat is deleted only once no player of the trigger side is this close.",500)
            RW_A_NUM(StuckTime,Stuck time,"Seconds without getting closer to its next waypoint before a boat counts as stuck.",60)

            RW_HEADING(HeadingBanks,Banks)
            RW_A_BOOL(ClearBanks,Clear banks,"Hide trees and bushes near every waypoint so boats do not snag. The change is permanent for the mission and visible to players.",false)
            RW_A_NUM(ClearRadius,Clear radius,"Meters around each waypoint.",8)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Spawns civilian boats that follow an exact route of waypoints, one way or in a loop, and flee when shot at. Reports spawns, losses and who killed them in the export. Lanes can also be created from rw_import.txt with waterwayAmbience instructions.";
        };
    };
#undef RW_MODULE
};
