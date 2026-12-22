// Attribute helpers. The inherited expression stores each value under the attribute class name, which is the variable the
// module functions read. Tooltips and labels avoid commas and apostrophes because they are passed as macro arguments.
#define QUOTE(x) #x
#define RW_N(P,N) P##_##N
// Properties are prefixed with the module class (RW_MODULE, defined around each module) because Eden converts any saved
// attribute whose property matches an engine attribute, such as Formation or Behaviour, into that engine attribute.
#define RW_PROP(N) QUOTE(RW_N(RW_MODULE,N))
#define RW_A_BOOL(N,LABEL,TIP,DEF) class N: Checkbox { property = RW_PROP(N); displayName = QUOTE(LABEL); tooltip = TIP; typeName = "BOOL"; defaultValue = QUOTE(DEF); };
#define RW_A_NUM(N,LABEL,TIP,DEF) class N: Edit { property = RW_PROP(N); displayName = QUOTE(LABEL); tooltip = TIP; typeName = "NUMBER"; defaultValue = QUOTE(DEF); };
// The Air trigger radius of the systems an air crew should find spawned (RW_fnc_airNear). TIP must have no commas.
#define RW_A_AIR(TIP) RW_A_NUM(AirTriggerRadius,Air trigger radius,TIP,4000)
#define RW_A_STR(N,LABEL,TIP,DEF) class N: Edit { property = RW_PROP(N); displayName = QUOTE(LABEL); tooltip = TIP; typeName = "STRING"; defaultValue = DEF; };
// Side values are the same lowercase words the import file uses, so both sources parse identically.
#define RW_A_SIDE(N,LABEL,TIP,DEF) class N: Combo { property = RW_PROP(N); displayName = QUOTE(LABEL); tooltip = TIP; typeName = "STRING"; defaultValue = DEF; \
    class Values { class East { name = "OPFOR"; value = "east"; }; class West { name = "BLUFOR"; value = "west"; }; \
    class Independent { name = "Independent"; value = "independent"; }; class Civilian { name = "Civilian"; value = "civilian"; }; }; };

// Section heading. Module attribute categories don't render, so this uses the same title-only control as the
// built-in Eden attribute windows; it stores no value.
#define RW_HEADING(N,TITLE) class N { data = "AttributeSystemSubcategory"; control = "SubCategory"; displayName = QUOTE(TITLE); title = QUOTE(TITLE); description = ""; };

// One AI Tweaks profile slot. P is the variable prefix and PL the name shown in the section headings.
#define RW_AI_SLOT(P,PL,SK,ACC,SHAKE,SPEED,SPOTD,SPOTT,COUR,COMM,GEN,RELOAD,WALK,STAND,ANIM,COVER,MINE,NVG) \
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
    RW_A_BOOL(RW_N(P,ForceWalk),Force walk,"Units walk until shots or a known enemy releases the whole group.",WALK) \
    RW_A_BOOL(RW_N(P,ForceStand),Force stand,"Units stay standing.",STAND) \
    RW_A_NUM(RW_N(P,AnimSpeedCoef),Animation speed,"1 is normal speed.",ANIM) \
    RW_HEADING(RW_N(P,HeadingFeatures),PL - AI Features) \
    RW_A_BOOL(RW_N(P,DisableCover),Disable cover,"",COVER) \
    RW_A_BOOL(RW_N(P,DisableMineDetection),Disable mine detection,"",MINE) \
    RW_A_BOOL(RW_N(P,DisableNVG),Disable night vision,"",NVG) \
    RW_A_BOOL(RW_N(P,DisableSuppression),Disable suppression,"",false) \
    RW_A_BOOL(RW_N(P,DisableAutoCombat),Disable auto combat,"",false) \
    RW_HEADING(RW_N(P,HeadingEquipment),PL - Equipment) \
    RW_A_STR(RW_N(P,RemoveItems),Items to remove,"Classnames of grenades or items removed from each unit. Separate with commas or new lines.","""""") \
    RW_A_STR(RW_N(P,Flashlight),Flashlight,"Weapon flashlight classname added to each unit. It switches on at night. Leave empty for none.","""""")

// Defender, detection and performance attributes shared by every objective module, read by RW_fnc_objectiveGarrisonSettings.
// PATROLMAX must match the maximum patrol radius the module's parser passes; 0 keeps every patrol on the minimum radius.
// OUTERCOUNT must match the outer patrol count the module's parser passes; 0 spawns no outer patrols.
#define RW_OBJ_DEFENDERS(CLASSES) RW_OBJ_DEFENDERS_LISTS(CLASSES,"""""",0,0)
#define RW_OBJ_DEFENDERS_DEF(CLASSES,PATROLMAX) RW_OBJ_DEFENDERS_LISTS(CLASSES,"""""",PATROLMAX,0)
#define RW_OBJ_DEFENDERS_OUTER(CLASSES,PATROLMAX,OUTERCOUNT) RW_OBJ_DEFENDERS_LISTS(CLASSES,"""""",PATROLMAX,OUTERCOUNT)
#define RW_OBJ_DEFENDERS_LISTS(CLASSES,PATROLS,PATROLMAX,OUTERCOUNT) \
    RW_HEADING(HeadingDefenders,Defenders) \
    RW_A_SIDE(DefenderSide,Defender side,"Side of the spawned defenders.","""east""") \
    RW_A_STR(DefenderClassnames,Defender classnames,"Infantry classnames for the sentries and for the patrols when Patrol classnames is empty. The first one always leads each group; the rest are picked at random. Empty spawns no sentries. Separate with commas or new lines.",CLASSES) \
    RW_A_NUM(SentryChance,Sentry chance,"Percent chance from 0 to 100 that the sentries spawn.",100) \
    RW_A_NUM(SentryMin,Minimum sentries,"Sentries hold posts around the site. 0 for none.",2) \
    RW_A_NUM(SentryMax,Maximum sentries,"",4) \
    RW_A_NUM(SentryRadius,Sentry radius,"Meters from the centre to the sentry posts.",25) \
    RW_A_NUM(PatrolChance,Patrol chance,"Percent chance from 0 to 100 that each patrol group spawns.",100) \
    RW_A_STR(PatrolClassnames,Patrol classnames,"Infantry classnames for the patrols. The first one always leads each group. Empty uses the defender classnames. Separate with commas or new lines.",PATROLS) \
    RW_A_NUM(PatrolCount,Patrol groups,"Groups that patrol a circle around the site. 0 for none.",1) \
    RW_A_NUM(PatrolMinSize,Minimum patrol size,"",2) \
    RW_A_NUM(PatrolMaxSize,Maximum patrol size,"",4) \
    RW_A_NUM(PatrolRadius,Minimum patrol radius,"Meters from the centre to the patrol circle.",100) \
    RW_A_NUM(PatrolRadiusMax,Maximum patrol radius,"Each patrol walks its own circle between the minimum and this radius. Below the minimum every patrol uses the minimum.",PATROLMAX) \
    RW_A_NUM(OuterPatrolCount,Outer patrol groups,"Groups that patrol a wider circle around the site. They use the patrol classnames and sizes. 0 for none.",OUTERCOUNT) \
    RW_A_NUM(OuterPatrolChance,Outer patrol chance,"Percent chance from 0 to 100 that each outer patrol group spawns.",100) \
    RW_A_NUM(OuterPatrolRadius,Minimum outer patrol radius,"Meters from the centre to the outer patrol circle.",200) \
    RW_A_NUM(OuterPatrolRadiusMax,Maximum outer patrol radius,"Each outer patrol walks its own circle between the minimum and this radius.",400) \
    RW_HEADING(HeadingDetection,Detection) \
    RW_A_NUM(DetectionThreshold,Detection threshold,"The defenders count as having detected the enemy once they know about one this well. The scale is 0 to 4; higher needs a clearer sighting. The enemy is the trigger side.",1.5) \
    RW_A_BOOL(DetectAI,Detect AI,"Off detects only players of the trigger side. On also detects their AI units. On costs more performance.",false) \
    RW_HEADING(HeadingPerformance,Performance) \
    RW_A_BOOL(DynamicSimulation,Use dynamic simulation,"Freeze the defenders while no player is near. The distance is the Dynamic Simulation setting in the Eden scenario attributes.",true) \
    RW_A_BOOL(LambsReinforce,LAMBS reinforce,"Lets LAMBS Danger send defender groups to help nearby friendly groups in contact.",true)

// Smell hint attributes shared by the objectives and Camp, read by RW_fnc_objectiveSmellSettings. RADIUS must match the
// default radius the module's parser passes. The messages default is empty because each module supplies its own.
#define RW_OBJ_SMELL(RADIUS) RW_OBJ_SMELL_DEF(RADIUS,true)
#define RW_OBJ_SMELL_DEF(RADIUS,ON) \
    RW_HEADING(HeadingSmell,Smell) \
    RW_A_BOOL(SmellHints,Smell hints,"Players of the trigger side who come near the site get one hint that they smell it. Players above the trigger height do not.",ON) \
    RW_A_NUM(SmellRadius,Smell radius,"Meters from the site. Minimum 10.",RADIUS) \
    class SmellMessages: Edit { property = RW_PROP(SmellMessages); control = "EditMulti5"; displayName = "Smell messages"; \
        tooltip = "One message per line. Each player gets one at random. Empty uses the built-in messages for this module."; typeName = "STRING"; defaultValue = """"""; };

// Intel drop attributes shared by every module that spawns enemy AI, read by RW_fnc_intelDropSettings.
// CHANCE is the percent default. CARRIERS is the defaultValue string, already quoted, and empty means every unit.
#define RW_INTEL_DROPS RW_INTEL_DROPS_DEF(0,"""""")
#define RW_INTEL_DROPS_DEF(CHANCE,CARRIERS) \
    RW_HEADING(HeadingIntel,Intel) \
    RW_A_NUM(IntelChance,Intel chance,"Percent chance from 0 to 100 that each carrier spawns with one intel item. 0 turns intel off.",CHANCE) \
    RW_A_STR(IntelCarriers,Intel carriers,"Unit classnames that can carry intel. Empty lets every unit this module spawns carry it. Separate with commas or new lines.",CARRIERS) \
    RW_A_STR(IntelItems,Intel items,"Item or magazine classnames players turn in at an Intel Turn-In. Each carrier gets one at random. Repeat a classname to make it more likely. Use magazines that no weapon loads or the AI may fire them. Separate with commas or spaces or new lines.","""rw_inv_enemy_map_01 rw_inv_enemy_map_02 rw_inv_enemy_map_03 rw_inv_enemy_map_04 rw_inv_enemy_map_05 rw_inv_enemy_map_06 rw_inv_enemy_map_07 rw_inv_enemy_map_08 rw_inv_enemy_map_09 rw_inv_enemy_map_10 rw_inv_infil_card_1 rw_inv_infil_card_2 rw_inv_infil_card_3 rw_inv_infil_card_4 rw_inv_ledger rw_inv_officer_id_1 rw_inv_officer_id_2 rw_inv_officer_id_3 rw_inv_officer_id_4 rw_inv_page""")

// Bad civi attributes shared by POW, HVT, Destroy, Destroy Comms and Camp, read by RW_fnc_bcSiteSettings.
#define RW_BAD_CIVI \
    RW_HEADING(HeadingBadCivi,Bad Civis) \
    RW_A_BOOL(BadCivis,Bad civis,"Spawns men who look unarmed and draw a pistol when the trigger side comes within 5 meters. They fight for the defender or sentry side. Off spawns none.",false) \
    RW_A_NUM(BadCiviCount,Bad civi count,"How many spawn at each site while Bad civis is on. 0 spawns none.",2) \
    RW_A_STR(BadCiviClassnames,Bad civi classnames,"Infantry classnames. Each man is one of these chosen at random. Separate with spaces or new lines.","""vn_c_men_22 vn_c_men_29 vn_c_men_01 vn_c_men_02 vn_c_men_03 vn_c_men_04""") \
    RW_A_STR(BadCiviWeapon,Bad civi weapon,"Classname of the weapon each man draws.","""hgun_Pistol_01_F""") \
    RW_A_STR(BadCiviMagazine,Bad civi magazine,"Classname of the magazine that weapon loads. One is given.","""10Rnd_9x21_Mag""")

// Booby-trap ring shared by Destroy, POW, HVT, Destroy Comms and Generic Objective, read by RW_fnc_btSiteSettings.
// Off lays nothing. The ring runs from the clear radius out to the clear radius plus the band.
#define RW_BOOBY_TRAPS \
    RW_HEADING(HeadingTraps,Booby Traps) \
    RW_A_BOOL(Traps,Booby traps,"Lays traps in a ring just outside the cleared ground when the site spawns. Off lays none.",false) \
    RW_A_NUM(TrapCountMin,Minimum traps,"Fewest traps in the ring.",2) \
    RW_A_NUM(TrapCountMax,Maximum traps,"Most traps in the ring.",4) \
    RW_A_NUM(TrapBand,Trap band,"Meters past the clear radius. The ring fills that band.",15) \
    RW_A_BOOL(PunjiSmall,Small punji,"Small punji pit.",true) \
    RW_A_BOOL(PunjiLarge,Large punji,"Large punji pit.",true) \
    RW_A_BOOL(ToePopper,Toe-popper,"Toe-popper.",true) \
    RW_A_BOOL(TripwireFrag,Tripwire frag,"Frag grenade on a tripwire.",true) \
    RW_A_BOOL(TripFlare,Trip flare,"Trip flare.",true)

// One Side Chat section. P is the PascalCase prefix (TextEast) and the parser reads TextEastAll, TextEastGlobal and so on.
#define RW_SC_CHANNELS(P) \
    RW_A_BOOL(RW_N(P,All),Disable all,"Blocks all six channels for this side. Vanilla only. ACRE is not affected.",false) \
    RW_A_BOOL(RW_N(P,Global),Global,"Stops this side sending on Global. Vanilla only. ACRE is not affected.",false) \
    RW_A_BOOL(RW_N(P,Side),Side,"Stops this side sending on Side. Vanilla only. ACRE is not affected.",false) \
    RW_A_BOOL(RW_N(P,Command),Command,"Stops this side sending on Command. Vanilla only. ACRE is not affected.",false) \
    RW_A_BOOL(RW_N(P,Group),Group,"Stops this side sending on Group. Vanilla only. ACRE is not affected.",false) \
    RW_A_BOOL(RW_N(P,Vehicle),Vehicle,"Stops this side sending on Vehicle. Vanilla only. ACRE is not affected.",false) \
    RW_A_BOOL(RW_N(P,Direct),Direct,"Stops this side sending on Direct. Vanilla only. ACRE is not affected.",false)

class CfgPatches {
    class rw_core {
        name = "RW Core";
        author = "RW";
        // RW_2 version, written into the mission export and the Map Index export as rwVersion so the backend knows
        // which version made a file. Keep it equal to version in mod.cpp. Bump it whenever an instruction type, a
        // setting, or an export or import field changes.
        rwVersion = "0.9.32";
        units[] = {"RW_Core_Module", "RW_Core_PlayerOptions", "RW_Core_RON", "RW_Core_EmplacedMunitions", "RW_Core_SensorSystem", "RW_Core_Remains", "RW_Core_AITweaks", "RW_Core_AreaPatrol", "RW_Core_FootPatrol", "RW_Core_NearAmbush", "RW_Core_WaterwayAmbush", "RW_Core_BoobyTrapArea", "RW_Core_Tracker", "RW_Core_Reinforcements", "RW_Core_MountedQRF", "RW_Core_Convoy", "RW_Core_BoatRoute", "RW_Core_LogisticsRoute", "RW_Core_RoadExport", "RW_Core_FlatArea", "RW_Core_WaterExport", "RW_Core_BuildingIndex", "RW_Core_FieldIndex", "RW_Core_MapIndex", "RW_Core_WaterwayAmbience", "RW_Core_CivilianTraffic", "RW_Core_CivilianTrailPatrol", "RW_Core_CivilianActivity", "RW_Core_AmbientSound", "RW_Core_LandAnimals", "RW_Core_PerfMonitor", "RW_Core_Destroy", "RW_Core_DestroyComms", "RW_Core_HVT", "RW_Core_POW", "RW_Core_POOSite", "RW_Core_MobileMortar", "RW_Core_MobileAA", "RW_Core_StaticDefense", "RW_Core_CompositionGrabber", "RW_Core_IntelTurnIn", "RW_Core_KitCarson", "RW_Core_Camp", "RW_Core_GenericObjective", "RW_Core_SmarterAA", "RW_Core_IgnoreAircraft", "RW_Core_EldestSon", "RW_Core_PsychWarfare", "RW_Core_Radio", "RW_Core_Wiretap", "RW_Core_Photograph", "RW_Core_SoilSample", "RW_Core_SR71Recovery", "RW_Core_Brightlight", "RW_Core_Debug", "RW_Core_Weather", "RW_Core_SideChat", "RW_Core_CovertDisguise", "RW_Core_AreaArsenal", "RW_Core_JIP", "RW_Core_HomeBase", "RW_Core_Spectator", "RW_Core_AICrew", "RW_Core_BadCivi", "RW_Core_Stabo", "RW_sb_Helper", "RW_sb_Harness"};
        weapons[] = {};
        requiredVersion = 2.10;
        requiredAddons[] = {"A3_Modules_F", "cba_main", "ace_main", "ace_captives", "ace_common", "ace_interact_menu", "ace_arsenal", "ace_spectator", "ace_field_rations", "ace_fastroping", "ace_medical", "ace_explosives", "loadorder_f_vietnam", "uns_main", "hssn_qtvn_nlf65", "hssn_qtvn_nlf68", "hssn_qtvn_pavn65", "hssn_qtvn_pavn68", "hssn_qtvn_civs"};
    };
};

class CfgFunctions {
    class RW {
        tag = "RW";
        class Core {
            file = "\rw_core\functions";
            class initChatCommand { postInit = 1; };
            class initVersionCheck { postInit = 1; };
            class versionReport {};
            class versionTellAdmins {};
            class moduleCore {};
            class importLoad {};
            class registerInstruction {};
            class pairsToHashMap {};
            class warn {};
            class exportRequest {};
            class exportReceive {};
            class exportBuild {};
            class exportLog {};
            class exportAuto {};
            class getSettings {};
            class parseList {};
            class readSettings {};
            class setResult {};
            class claimId {};
            class posToGrid {};
            class gridToPos {};
            class simplifyPath {};
            class spawnScheduler {};
            class cacheNear {};
            class airNear {};
            class airTrigger {};
            class inArea {};
            class areaCorners {};
        };
        class PlayerOptions {
            file = "\rw_core\functions";
            class modulePlayerOptions {};
            class initPlayerOptions { postInit = 1; };
            class poViewLimits {};
            class poTraits {};
            class poSetTraits {};
            class poFaces {};
            class poRations {};
            class poPainSounds {};
            class poBodyBags {};
            class poNotebook {};
            class poNotebookOpen {};
            class poNotebookLoad {};
            class poNotebookSave {};
            class poNotebookClear {};
            class poNotebookAnim {};
        };
        class RON {
            file = "\rw_core\functions";
            class moduleRON {};
            class initRON { postInit = 1; };
            class roParseSettings {};
            class roLeader {};
            class roTake {};
            class roMove {};
            class roApply {};
            class roMatch {};
            class roSide {};
            class roPosOk {};
            class roReport {};
            class roForget {};
            class roWipe {};
        };
        class EmplacedMunitions {
            file = "\rw_core\functions";
            class moduleEmplacedMunitions {};
            class initEmplacedMunitions { postInit = 1; };
            class emParseSettings {};
            class emTrack {};
            class emMagazine {};
            class emDetonator {};
            class emScan {};
            class emRestore {};
            class emReport {};
            class emCapture {};
            class emRequest {};
            class emLink {};
            class emConnectable {};
        };
        class SensorSystem {
            file = "\rw_core\functions";
            class moduleSensorSystem {};
            class snParseSettings {};
            class snTrack {};
            class snRestore {};
            class snRemove {};
            class snClock {};
            class snReport {};
        };
        class Remains {
            file = "\rw_core\functions";
            class moduleRemains {};
            class rmParseSettings {};
            class rmRestore {};
            class rmBody {};
            class rmTrack {};
            class rmKilled {};
            class rmBagged {};
            class rmTick {};
            class rmPos {};
            class rmBase {};
            class rmRemove {};
            class rmRow {};
            class rmReport {};
        };
        class AITweaks {
            file = "\rw_core\functions";
            class moduleAITweaks {};
            class initAITweaks { postInit = 1; };
            class aiParseProfile {};
            class aiConfigureUnit {};
            class aiReleaseWalk {};
            class aiWalkWatch {};
            class aiFlashlights {};
        };
        class SmarterAA {
            file = "\rw_core\functions";
            class moduleSmarterAA {};
            class aaParseSettings {};
            class aaTick {};
            class aaScanGuns {};
            class aaGunInfo {};
            class aaAirType {};
            class aaGunTick {};
            class aaCanSee {};
            class aaReleasable {};
            class aaSolution {};
            class aaFireLoop {};
            class aaKilled {};
            class aaReport {};
            class aaDebugDraw {};
        };
        class IgnoreAircraft {
            file = "\rw_core\functions";
            class moduleIgnoreAircraft {};
            class iaParseSettings {};
            class iaIgnorable {};
            class iaExempt {};
            class iaGroup {};
            class iaTick {};
        };
        class EldestSon {
            file = "\rw_core\functions";
            class moduleEldestSon {};
            class initEldestSon { postInit = 1; };
            class esParseSettings {};
            class esCounts {};
            class esReport {};
            class esTag {};
            class esFired {};
            class esDetonate {};
            class esPlant {};
        };
        class PsychWarfare {
            file = "\rw_core\functions";
            class modulePsychWarfare {};
            class initPsychWarfare { postInit = 1; };
            class pyParseSettings {};
            class pyFactor {};
            class pyTier {};
            class pyCounts {};
            class pyReport {};
            class pyRefresh {};
            class pySkillFactor {};
            class pyApply {};
            class pyTag {};
            class pyPlant {};
        };
        class Radio {
            file = "\rw_core\functions";
            class moduleRadio {};
            class initRadio { postInit = 1; };
            class rdParseSettings {};
            class rdCrossings {};
            class rdStart {};
            class rdStop {};
            class rdSetBattery {};
            class rdPatrol {};
            class rdHunters {};
            class rdHunt {};
            class rdTrail {};
            class rdReport {};
            class rdScan {};
            class rdFilterLoadout {};
        };
        class Contacts {
            file = "\rw_core\functions";
            class trackContacts {};
            class recordContact {};
            class tagFrom {};
            class tagGone {};
            class tagLog {};
            class airKilled {};
            class airHits { postInit = 1; };
            class prTick {};
        };
        class Cargo {
            file = "\rw_core\functions";
            class parseCargo {};
            class fillCargo {};
        };
        class Intel {
            file = "\rw_core\functions";
            class intelDropSettings {};
            class intelDrop {};
        };
        class IntelTurnIn {
            file = "\rw_core\functions";
            class moduleIntelTurnIn {};
            class initIntelTurnIn { preInit = 1; };
            class itInstruction {};
            class itParseSettings {};
            class itCreate {};
            class itAttach {};
            class itAction {};
            class itTurnIn {};
            class itReport {};
        };
        class KitCarson {
            file = "\rw_core\functions";
            class moduleKitCarson {};
            class initKitCarson { preInit = 1; };
            class kcInstruction {};
            class kcParseSettings {};
            class kcLines {};
            class kcCreate {};
            class kcAction {};
            class kcTalk {};
            class kcReport {};
        };
        class Wiretap {
            file = "\rw_core\functions";
            class moduleWiretap {};
            class initWiretap { preInit = 1; };
            class wtInstruction {};
            class wtParseSettings {};
            class wtLine {};
            class wtCreate {};
            class wtSpawn {};
            class wtPole {};
            class wtWire {};
            class wtAction {};
            class wtClimb {};
            class wtMove {};
            class wtPlace {};
            class wtRetrieve {};
            class wtReport {};
        };
        class Compositions {
            file = "\rw_core\functions";
            class parseComposition {};
            class spawnComposition {};
        };
        class CompositionGrabber {
            file = "\rw_core\functions";
            class moduleCompositionGrabber {};
            class cgBuild {};
            class cgGrab {};
        };
        class Objectives {
            file = "\rw_core\functions";
            class objectiveGarrisonSettings {};
            class objectiveGarrison {};
            class objectiveResult {};
            class objectiveComplete {};
            class objectiveSite {};
            class objectiveDecoys {};
            class objectivePerson {};
            class objectiveCaptive {};
            class objectiveIdentity {};
            class objectiveSmellSettings {};
            class objectiveSmell {};
            class objectiveRove {};
            class objectiveSentryIdle {};
            class objectiveDebug {};
        };
        class Destroy {
            file = "\rw_core\functions";
            class moduleDestroy {};
            class initDestroy { preInit = 1; };
            class dsInstruction {};
            class dsParseSettings {};
            class dsCreate {};
            class dsSpawn {};
            class dsReport {};
        };
        class DestroyComms {
            file = "\rw_core\functions";
            class moduleDestroyComms {};
            class initDestroyComms { preInit = 1; };
            class dcInstruction {};
            class dcParseSettings {};
            class dcCreate {};
            class dcSpawn {};
            class dcCut {};
            class dcReport {};
        };
        class Photograph {
            file = "\rw_core\functions";
            class modulePhotograph {};
            class initPhotograph { preInit = 1; };
            class phInstruction {};
            class phParseSettings {};
            class phCreate {};
            class phSpawn {};
            class phCamera {};
            class phShot {};
            class phPhoto {};
            class phFilm {};
            class phRecord {};
            class phRecon {};
            class phReconEnable {};
            class phMiss {};
            class phAddToRoll {};
            class phFilmIds {};
            class phTurnIn {};
            class phReport {};
        };
        class SoilSample {
            file = "\rw_core\functions";
            class moduleSoilSample {};
            class initSoilSample { preInit = 1; };
            class ssInstruction {};
            class ssParseSettings {};
            class ssCreate {};
            class ssSite {};
            class ssCollect {};
            class ssRecord {};
            class ssTurnIn {};
            class ssReport {};
        };
        class SR71Recovery {
            file = "\rw_core\functions";
            class moduleSR71Recovery {};
            class initSR71Recovery { preInit = 1; };
            class srInstruction {};
            class srParseSettings {};
            class srCreate {};
            class srSpawn {};
            class srTurnIn {};
            class srReport {};
        };
        class Brightlight {
            file = "\rw_core\functions";
            class moduleBrightlight {};
            class initBrightlight { preInit = 1; };
            class blInstruction {};
            class blParseSettings {};
            class blCreate {};
            class blSpawn {};
            class blEffects {};
            class blSeat {};
            class blPilot {};
            class blCapture {};
            class blReport {};
        };
        class GenericObjective {
            file = "\rw_core\functions";
            class moduleGenericObjective {};
            class initGenericObjective { preInit = 1; };
            class goInstruction {};
            class goParseSettings {};
            class goCreate {};
            class goSpawn {};
            class goReport {};
        };
        class HVT {
            file = "\rw_core\functions";
            class moduleHVT {};
            class initHVT { preInit = 1; };
            class hvInstruction {};
            class hvParseSettings {};
            class hvCreate {};
            class hvSpawn {};
            class hvReport {};
        };
        class POW {
            file = "\rw_core\functions";
            class modulePOW {};
            class initPOW { preInit = 1; };
            class pwInstruction {};
            class pwParseSettings {};
            class pwCreate {};
            class pwSpawn {};
            class pwReport {};
        };
        class POOSite {
            file = "\rw_core\functions";
            class modulePOOSite {};
            class initPOOSite { preInit = 1; };
            class psInstruction {};
            class psParseSettings {};
            class psCreate {};
            class psSpawn {};
            class psFire {};
            class psReport {};
        };
        class MobileMortar {
            file = "\rw_core\functions";
            class moduleMobileMortar {};
            class initMobileMortar { preInit = 1; };
            class mmInstruction {};
            class mmParseSettings {};
            class mmCreate {};
            class mmSpawn {};
            class mmCycle {};
            class mmSite {};
            class mmReport {};
        };
        class MobileAA {
            file = "\rw_core\functions";
            class moduleMobileAA {};
            class initMobileAA { preInit = 1; };
            class maInstruction {};
            class maParseSettings {};
            class maCreate {};
            class maSpawn {};
            class maCycle {};
            class maFromAir {};
            class maAirKilled {};
            class maReport {};
        };
        class StaticDefense {
            file = "\rw_core\functions";
            class moduleStaticDefense {};
            class initStaticDefense { preInit = 1; };
            class sdInstruction {};
            class sdParseSettings {};
            class sdCreate {};
            class sdSpawn {};
            class sdWatch {};
            class sdReport {};
        };
        class Camp {
            file = "\rw_core\functions";
            class moduleCamp {};
            class initCamp { preInit = 1; };
            class cpInstruction {};
            class cpParseSettings {};
            class cpCreate {};
            class cpSpawn {};
            class cpAlert {};
            class cpReport {};
        };
        class BadCivi {
            file = "\rw_core\functions";
            class moduleBadCivi {};
            class initBadCivi { preInit = 1; };
            class bcInstruction {};
            class bcParseSettings {};
            class bcCreate {};
            class bcSetup {};
            class bcTry {};
            class bcSpawn {};
            class bcSiteSettings {};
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
            class fpBreakWatch {};
            class fpBreakRun {};
            class fpSpawn {};
            class fpCache {};
            class fpLeave {};
            class fpReport {};
        };
        class Footprints {
            file = "\rw_core\functions";
            class initFootprints { postInit = 1; };
            class ftServerLoop {};
            class ftFootwear {};
            class ftSync {};
            class ftApply {};
            class ftDraw {};
        };
        class CivilianTrailPatrol {
            file = "\rw_core\functions";
            class moduleCivilianTrailPatrol {};
            class initCivilianTrailPatrol { preInit = 1; };
            class tpInstruction {};
            class tpParseSettings {};
            class tpCreate {};
            class tpSpawn {};
            class tpReport {};
        };
        class NearAmbush {
            file = "\rw_core\functions";
            class moduleNearAmbush {};
            class initNearAmbush { preInit = 1; };
            class naInstruction {};
            class naParseSettings {};
            class naCreate {};
            class naTick {};
            class naPlayers {};
            class naSlots {};
            class naLine {};
            class naSpawn {};
            class naSpring {};
            class naSuppress {};
            class naReport {};
        };
        class WaterwayAmbush {
            file = "\rw_core\functions";
            class moduleWaterwayAmbush {};
            class initWaterwayAmbush { preInit = 1; };
            class wyInstruction {};
            class wyParseSettings {};
            class wyCreate {};
            class wyReach {};
            class wySlots {};
            class wyWater {};
            class wyTick {};
            class wyPlayers {};
            class wySpawn {};
            class wySpring {};
            class wyReport {};
        };
        class BoobyTrapArea {
            file = "\rw_core\functions";
            class moduleBoobyTrapArea {};
            class initBoobyTrapArea { preInit = 1; };
            class btInstruction {};
            class btParseSettings {};
            class btTypes {};
            class btPoint {};
            class btFit {};
            class btCreate {};
            class btTick {};
            class btPlace {};
            class btMine {};
            class btClasses {};
            class btSplit {};
            class btComposition {};
            class btCount {};
            class btReport {};
            class btSiteSettings {};
            class btObjective {};
        };
        class Tracker {
            file = "\rw_core\functions";
            class moduleTracker {};
            class initTracker { preInit = 1; };
            class trInstruction {};
            class trParseSettings {};
            class trCreate {};
            class trSpawn {};
            class trReport {};
            class trRecord {};
            class trHunt {};
            class trDirection {};
            class trFilterTargets {};
            class trSignalShot {};
            class trDog {};
            class trDogTick {};
            class trSound {};
            class trDebug {};
        };
        class Reinforcements {
            file = "\rw_core\functions";
            class moduleReinforcements {};
            class initReinforcements { preInit = 1; };
            class rfInstruction {};
            class rfParseSettings {};
            class rfCreate {};
            class rfSpawn {};
            class rfHunt {};
            class rfReport {};
            class rfPos {};
            class rfCommsCut {};
        };
        class MountedQRF {
            file = "\rw_core\functions";
            class moduleMountedQRF {};
            class initMountedQRF { preInit = 1; };
            class mqInstruction {};
            class mqParseSettings {};
            class mqCreate {};
            class mqSpawn {};
            class mqMonitor {};
            class mqReport {};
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
            class cvCache {};
            class cvMonitor {};
            class cvReport {};
        };
        class BoatRoute {
            file = "\rw_core\functions";
            class moduleBoatRoute {};
            class initBoatRoute { preInit = 1; };
            class brInstruction {};
            class brParseSettings {};
            class brEdge {};
            class brCreate {};
            class brSpawn {};
            class brCache {};
            class brMove {};
            class brMonitor {};
            class brReport {};
        };
        class LogisticsRoute {
            file = "\rw_core\functions";
            class moduleLogisticsRoute {};
            class initLogisticsRoute { preInit = 1; };
            class lrInstruction {};
            class lrParseSettings {};
            class lrStages {};
            class lrPlan {};
            class lrAlong {};
            class lrCreate {};
            class lrTick {};
            class lrAdvance {};
            class lrLive {};
            class lrSpawn {};
            class lrPacks {};
            class lrHandoff {};
            class lrClear {};
            class lrDespawn {};
            class lrMan {};
            class lrGuard {};
            class lrStash {};
            class lrMules {};
            class lrAction {};
            class lrTalk {};
            class lrDrop {};
            class lrReport {};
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
        class BuildingIndex {
            file = "\rw_core\functions";
            class moduleBuildingIndex {};
            class biTypes {};
            class biRole {};
            class biId {};
            class biGroup {};
            class biProbe {};
            class biScan {};
        };
        class FieldIndex {
            file = "\rw_core\functions";
            class moduleFieldIndex {};
            class fiMatch {};
            class fiGroup {};
            class fiRect {};
            class fiProbe {};
            class fiScan {};
        };
        class MapIndex {
            file = "\rw_core\functions";
            class moduleMapIndex {};
            class miBundle {};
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
            class waSites {};
            class waShore {};
            class waPlan {};
            class waAnimals {};
        };
        class CivilianTraffic {
            file = "\rw_core\functions";
            class moduleCivilianTraffic {};
            class initCivilianTraffic { preInit = 1; };
            class ctInstruction {};
            class ctParseSettings {};
            class ctRoute {};
            class ctTrip {};
            class ctCreate {};
            class ctSpawn {};
            class ctDrive {};
            class ctRelease {};
            class ctReport {};
        };
        class CivilianActivity {
            file = "\rw_core\functions";
            class moduleCivilianActivity {};
            class initCivilianActivity { preInit = 1; };
            class caInstruction {};
            class caParseSettings {};
            class caHomes {};
            class caShore {};
            class caFields {};
            class caSpread {};
            class caAssign {};
            class caCreate {};
            class caObjects {};
            class caPaths {};
            class caSpawn {};
            class caDespawn {};
            class caTick {};
            class caStep {};
            class caSleep {};
            class caWork {};
            class caWalk {};
            class caLight {};
            class caRectPoint {};
            class caAsleep {};
            class caDescribe {};
            class caAction {};
            class caTalk {};
            class caAnswer {};
            class caKilled {};
            class caReport {};
        };
        class AmbientSound {
            file = "\rw_core\functions";
            class moduleAmbientSound {};
            class initAmbientSound { preInit = 1; };
            class asInstruction {};
            class asParseSettings {};
            class asCreate {};
            class asSource {};
            class asFire {};
            class asPlay {};
            class asPlayLocal {};
        };
        class LandAnimals {
            file = "\rw_core\functions";
            class moduleLandAnimals {};
            class initLandAnimals { preInit = 1; };
            class laInstruction {};
            class laParseSettings {};
            class laCreate {};
            class laPick {};
            class laTick {};
        };
        class PerfMonitor {
            file = "\rw_core\functions";
            class modulePerfMonitor {};
            class initPerfMonitor { postInit = 1; };
            class pmRequest {};
            class pmTick {};
            class pmReport {};
            class pmCollect {};
            class pmHeadlessRequest {};
            class pmHeadlessStore {};
            class pmShow {};
        };
        class Weather {
            file = "\rw_core\functions";
            class moduleWeather {};
            class wxParseSettings {};
            class wxPreset {};
            class wxClock {};
            class wxDate {};
            class wxApply {};
            class wxReport {};
            class wxRequest {};
            class wxMenu {};
        };
        class SideChat {
            file = "\rw_core\functions";
            class moduleSideChat {};
            class initSideChat { postInit = 1; };
            class scParseSettings {};
            class scApply {};
        };
        class CovertDisguise {
            file = "\rw_core\functions";
            class moduleCovertDisguise {};
            class initCovertDisguise { postInit = 1; };
            class cdParseSettings {};
            class cdApply {};
            class cdNear {};
            class cdWatch {};
        };
        class AreaArsenal {
            file = "\rw_core\functions";
            class moduleAreaArsenal {};
            class initAreaArsenal { preInit = 1; };
            class azInstruction {};
            class azParseSettings {};
            class azCreate {};
            class azSync {};
        };
        class JIP {
            file = "\rw_core\functions";
            class moduleJIP {};
            class initJIP { preInit = 1; };
            class jpInstruction {};
            class jpParseSettings {};
            class jpCreate {};
            class jpSync {};
            class jpGrace {};
            class jpTeleport {};
        };
        class HomeBase {
            file = "\rw_core\functions";
            class moduleHomeBase {};
            class initHomeBase { preInit = 1; };
            class hbInstruction {};
            class hbParseSettings {};
            class hbCreate {};
            class hbContains {};
            class hbOutside {};
            class hbStepOut {};
            class hbMoveOut {};
            class hbPathOutside {};
            class hbEdge {};
            class hbWatch {};
            class hbRations {};
            class hbReport {};
        };
        class Spectator {
            file = "\rw_core\functions";
            class moduleSpectator {};
            class initSpectator { preInit = 1; };
            class spInstruction {};
            class spParseSettings {};
            class spCreate {};
            class spSync {};
            class spEnter {};
            class spRestore {};
        };
        class AICrew {
            file = "\rw_core\functions";
            class moduleAICrew {};
            class initAICrew { preInit = 1; };
            class acInstruction {};
            class acParseSettings {};
            class acCreate {};
            class acSync {};
            class acRequest {};
            class acDismiss {};
            class acRelease {};
            class acFollow {};
            class acMonitor {};
        };
        class Stabo {
            file = "\rw_core\functions";
            class moduleStabo {};
            class initStabo { preInit = 1; };
            class sbInstruction {};
            class sbParseSettings {};
            class sbCreate {};
            class sbSync {};
            class sbDrop {};
            class sbRaise {};
            class sbAttach {};
            class sbFollow {};
            class sbBoard {};
            class sbRelease {};
        };
        class Debug {
            file = "\rw_core\functions";
            class moduleDebug {};
            class initDebug { postInit = 1; };
            class dbDraw {};
            class dbShow {};
            class dbRequest {};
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
    class RW_AdminTools: NO_CATEGORY {
        displayName = "RW Admin Tools";
    };
    class RW_Objectives: NO_CATEGORY {
        displayName = "RW Objectives";
    };
    class RW_QOL: NO_CATEGORY {
        displayName = "RW QOL";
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
                defaultValue = """RW_Campaign1""";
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
            RW_A_NUM(CamouflageCoef,Camouflage,"Lower is harder for AI to see. 1 is the game default.",0.2)
            RW_A_NUM(AudibleCoef,Audibility,"Lower is harder for AI to hear. 1 is the game default.",0.2)
            RW_A_NUM(OverrideCamouflageCoef,Override camouflage,"Camouflage for the override units below.",0.6)
            RW_A_NUM(OverrideAudibleCoef,Override audibility,"Audibility for the override units below.",0.6)
            RW_A_STR(TraitOverrideUnits,Trait override units,"Unit classnames that use the override values instead. Separate with commas or new lines.","""""")
            RW_HEADING(HeadingFaces,Forced Faces)
            RW_A_BOOL(ForcedFacesEnabled,Force faces,"Players in the forced face units get a face from the face list.",false)
            RW_A_NUM(FaceCheckInterval,Face check interval,"Seconds between checks that re-apply a forced face.",300)
            RW_A_STR(ForcedFaceUnits,Forced face units,"Unit classnames that get a forced face. Separate with commas or new lines.","""""")
            // Written out because the classname list contains commas, which the attribute macros treat as argument breaks.
            class ForcedFaces: Edit {
                property = "RW_Core_PlayerOptions_ForcedFaces";
                displayName = "Forced faces";
                tooltip = "Face classnames to pick from. Separate with commas or new lines.";
                typeName = "STRING";
                defaultValue = """vn_b_AsianHead_A3_06_02,vn_b_AsianHead_A3_07_02,vn_b_AsianHead_A3_07_03,vn_b_AsianHead_A3_07_04,vn_b_AsianHead_A3_07_05,vn_b_AsianHead_A3_07_06,vn_b_AsianHead_A3_07_07,vn_b_AsianHead_A3_07_08,vn_b_AsianHead_A3_07_09""";
            };
            RW_HEADING(HeadingACE,ACE)
            RW_A_BOOL(RationsExemptEnabled,Rations exemption,"Players in the exempt units do not get hungry or thirsty. Requires ACE Field Rations.",true)
            RW_A_STR(RationsExemptUnits,Rations exempt units,"Unit classnames exempt from hunger and thirst. Separate with commas or new lines.","""vn_b_men_aircrew_05""")
            RW_A_BOOL(LimitPainSounds,Mute pain moans,"Mutes player ACE Medical moaning. Hit sounds still play.",true)
            RW_A_BOOL(CarryBodyBags,Carry body bags,"Lets players drag and carry ACE body bags.",true)
            RW_HEADING(HeadingNotebook,Notebook)
            RW_A_BOOL(NotebookGiveAll,Give notebook,"Hands every player the notebook item again after respawn. The notebook opens from the self-interaction menu when this is on or the player carries the item.",true)
            RW_A_STR(NotebookItem,Notebook item,"Item a player must carry to open the notebook. Give notebook hands one to every player.","""acex_intelitems_notepad""")
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Player restrictions and quality-of-life settings, applied on each player machine. Configure everything here. If rw_import.txt has a playerOptions section, it replaces all of these values; keys it leaves out use the built-in defaults.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_RON
    class RW_Core_RON: Module_F {
        scope = 2;
        displayName = "RON System";
        category = "RW_Core";
        function = "RW_fnc_moduleRON";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_BOOL(Debug,Debug,"Log RONs set / teams moved / wipes and dropped saves to the server RPT.",false)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Remain Overnight. Place one per mission. A group leader uses the ACE self action RON Here? and confirms. Every player in the group is then saved as they stand: position, direction and loadout. Members in a vehicle, in water or in the air are not saved. The saves go out in the next #rwexport under the ID ron, and the backend sends them back in the ron settings section of rw_import.txt. Next session everyone starts at their slot. The leader uses Move Team to RON? and confirms, and each group member with a save on the same side is moved to their spot with their saved loadout. Members without a save stay. A save is used once and is used even if that player died or a new RON was set before the move. A save nobody moved to is not exported again. A player who dies loses the RON set this session. Logged-in admins wipe a save with #rwwipe and a name or UID or with the ACE action on that player.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_EmplacedMunitions
    class RW_Core_EmplacedMunitions: Module_F {
        scope = 2;
        displayName = "Emplaced Munitions";
        category = "RW_Core";
        function = "RW_fnc_moduleEmplacedMunitions";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_BOOL(Debug,Debug,"Log restores links and the export count to the server RPT and draw each munition as a debug map marker. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Place one per mission. Mines and claymores that players placed through ACE are still in place and armed next session. Each claymore is linked again to the clacker of the player who placed it once that player is back with a matching detonator. A claymore whose owner is not there stays armed and unlinked and any player with a matching detonator can link it with the Connect emplaced explosive self-action. Timers and RW booby traps are not kept. If rw_import.txt has an emplacedMunitions settings section it replaces the Eden values. The munitions are reported under the ID emplaced.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_SensorSystem
    class RW_Core_SensorSystem: Module_F {
        scope = 2;
        displayName = "Sensor System";
        category = "RW_Core";
        function = "RW_fnc_moduleSensorSystem";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_BOOL(Debug,Debug,"Log each recorded and restored sensor to the server RPT and draw each sensor as a debug map marker. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Place one per mission. Needs the Glass mod. Records every Glass MINISID and relay MINISID sensor that players plant and reports its id, type, position, planter and the date and time it was planted under the ID sensors. Sensors recovered or destroyed this session are listed as removed with how and by whom and when. The backend decides what intel each sensor gives so Glass sensor reports to receivers and the relay log are turned off. Sensors still in place come back next session when rw_import.txt sends them in its sensorSystem settings section. Sensors placed in Eden are not recorded.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_Remains
    class RW_Core_Remains: Module_F {
        scope = 2;
        displayName = "Remains";
        category = "RW_Core";
        function = "RW_fnc_moduleRemains";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_BOOL(Debug,Debug,"Log each body and body bag recorded or put back or recovered to the server RPT and draw each one in the field as a debug map marker. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Place one per mission. Records each player who dies outside every Home Base's exclusion area with his unit class, loadout and face, and keeps his body from the garbage collector. An ACE body bag made from that body keeps the same record. Bodies and bags still in the field are reported under the ID remains with no player name or UID. One brought into a Home Base's exclusion area by a player or vehicle is listed as removed and recovered. Next session rw_import.txt sends them back in its remains settings section and each one is put back where it lay: a body dead in the same class, loadout and face; a bag as the same bag.";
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
            RW_A_BOOL(Debug,Debug,"Log each configured unit and its profile to the RPT of the machine that owns it.",false)

            // Default applies to every unit of the side that is not matched by another slot.
            RW_HEADING(HeadingDefault,Default Profile)
            RW_A_BOOL(Default_Enabled,Enabled,"Apply this profile to units not matched by another slot.",true)
            RW_AI_SLOT(Default,Default,true,0.1,0.1,0.1,0.1,0.1,1,1,0.1,0.3,true,true,1.2,false,true,true)

            RW_HEADING(HeadingSlot2,Slot 2 Profile)
            RW_A_BOOL(Slot2_Enabled,Enabled,"Apply this profile to the unit classes listed below.",true)
            RW_A_STR(Slot2_Name,Name,"Used in log messages. Do not call it default.","""AA Gunners""")
            RW_A_STR(Slot2_Classnames,Unit classnames,"Unit classnames that use this profile. Separate with commas or new lines.","""O_hssn_pavn65_gunner_dshkm""")
            RW_AI_SLOT(Slot2,Slot 2,true,0.9,0.8,0.9,1,0.9,1,0.8,0.9,0.75,false,false,1,true,true,true)

            RW_HEADING(HeadingSlot3,Slot 3 Profile)
            RW_A_BOOL(Slot3_Enabled,Enabled,"Apply this profile to the unit classes listed below.",false)
            RW_A_STR(Slot3_Name,Name,"Used in log messages. Do not call it default.","""AA""")
            RW_A_STR(Slot3_Classnames,Unit classnames,"Unit classnames that use this profile. Separate with commas or new lines.","""""")
            RW_AI_SLOT(Slot3,Slot 3,true,0.6,0.1,0.6,0.9,0.8,1,0.7,0.1,0.3,false,false,1,false,true,false)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Applies skill profiles to AI of the target side, on the server and headless clients. Configure up to three profiles here. If rw_import.txt has an aiTweaks entry for the side, it replaces all three.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_SmarterAA
    class RW_Core_SmarterAA: Module_F {
        scope = 2;
        displayName = "Smarter AA";
        category = "RW_Core";
        function = "RW_fnc_moduleSmarterAA";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(GunWhitelist,Gun whitelist,"Static weapon classnames this module manages. Child classes are included. Required. Any other gun keeps the normal game AI. Separate with commas or new lines.","""vn_o_nva_static_dshkm_high_02 vn_o_nva_static_zgu1_01 vn_o_nva_static_zpu4""")
            RW_A_BOOL(Debug,Debug,"Log state changes and bursts to the server RPT and draw each gun as a debug map marker. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingHearing,Hearing)
            RW_A_NUM(AudibleRangeHelo,Helicopter hearing range,"Meters at which crews hear a helicopter with its engine on and turn their gun toward it.",2500)
            RW_A_NUM(AudibleRangePlane,Plane hearing range,"Meters at which crews hear a propeller plane. Jets are never heard because they arrive before their sound.",2000)

            RW_HEADING(HeadingFire,Scripted Fire)
            RW_A_BOOL(Blindfire,Blind fire,"Crews fire at the sound of an aircraft they cannot see through the canopy.",true)
            RW_A_NUM(BlindfireRange,Blind fire range,"Meters. Minimum 100.",800)
            RW_A_BOOL(AimedFire,Aimed fire,"Crews fire aimed bursts at an aircraft they can see but that is too far for the normal AI to shoot at.",true)
            RW_A_NUM(AimedRange,Aimed fire range,"Meters. At least the blind fire range.",1800)
            RW_A_BOOL(FireHelos,Fire at helicopters,"Scripted fire may target helicopters. Crews still hear and track every aircraft.",true)
            RW_A_BOOL(FirePlanes,Fire at planes,"Scripted fire may target propeller planes. Off leaves a spotter plane circling high alone.",false)
            RW_A_STR(FireBlacklist,Aircraft blacklist,"Aircraft classnames scripted fire never targets. Child classes are included. Separate with commas or new lines.","""""")

            RW_HEADING(HeadingAccuracy,Accuracy)
            RW_A_NUM(ErrorBase,Base error,"Meters of scatter on a hovering aircraft.",7)
            RW_A_NUM(ErrorPerMs,Error per crossing speed,"Extra meters of scatter for each meter per second the aircraft crosses the line of fire. Higher makes speed better protection.",0.5)
            RW_A_NUM(ErrorMax,Maximum error,"Meters. Caps the scatter so misses still pass near the aircraft.",45)
            RW_A_NUM(RampTime,Tracking time,"Seconds of tracking one aircraft for the scatter to shrink from the start to the end multiplier.",60)
            RW_A_NUM(RampStart,Start multiplier,"Scatter multiplier on the first burst at a new aircraft.",1.5)
            RW_A_NUM(RampEnd,End multiplier,"Scatter multiplier after the full tracking time.",0.45)
            RW_A_NUM(AimedErrorFactor,Aimed fire multiplier,"Scatter multiplier when the crew can see the aircraft.",0.35)

            RW_HEADING(HeadingBursts,Bursts)
            RW_A_NUM(BurstMin,Minimum burst,"Rounds per scripted burst.",6)
            RW_A_NUM(BurstMax,Maximum burst,"",12)
            RW_A_NUM(ShotInterval,Shot interval,"Seconds between rounds in a burst. Minimum 0.05.",0.15)
            RW_A_NUM(PauseMin,Minimum pause,"Seconds between bursts.",3)
            RW_A_NUM(PauseMax,Maximum pause,"",7)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Place one per mission. AI crews of the whitelisted static guns hear helicopters and propeller planes coming and turn toward the sound, fire blind through canopy with lead, and fire aimed bursts at aircraft too far for the normal AI. Once the normal AI is willing to fight it takes over. Works on editor-placed and spawned guns whose crews stay on the server. Reports in the export the aircraft heard and the aircraft shot down. If rw_import.txt has a smarterAA settings section, it replaces all of these values.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_IgnoreAircraft
    class RW_Core_IgnoreAircraft: Module_F {
        scope = 2;
        displayName = "Ignore Aircraft";
        category = "RW_Core";
        function = "RW_fnc_moduleIgnoreAircraft";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_SIDE(Side,Side,"AI groups of this side ignore hostile aircraft that are high or fast.","""east""")
            RW_A_STR(ExemptClassnames,Exempt classnames,"Unit or vehicle classnames. A group with one of these units or with a unit in one of these vehicles is left alone and fights aircraft as normal. Use it for anti-aircraft crews. Crews of Smarter AA guns are always left alone. Separate with commas or new lines.","""O_hssn_pavn65_gunner_dshkm""")
            RW_A_BOOL(Debug,Debug,"Log each aircraft that becomes ignored or a target again to the server RPT and draw each hostile aircraft as a debug map marker. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingAircraft,Aircraft)
            RW_A_NUM(IgnoreHeight,Ignore height,"Meters above the ground. A hostile aircraft higher than this is ignored. Minimum 1.",30)
            RW_A_NUM(IgnoreSpeed,Ignore speed,"Kilometers per hour. A hostile aircraft faster than this is ignored at any height. 0 turns the speed rule off. An aircraft below both limits is a normal target so a landing helicopter can be shot at.",60)
            RW_A_STR(AircraftClassnames,Always ignored aircraft,"Aircraft classnames that are ignored at any height and speed. Child classes are included. Separate with commas or new lines.","""""")

            RW_HEADING(HeadingBehavior,Behavior)
            RW_A_BOOL(RestoreBehaviour,Stay on task,"A group that is in combat mode only because of ignored aircraft is put back to the behaviour it had before and carries on with its waypoints. A group that knows about any other enemy keeps fighting.",true)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Place one per mission. AI groups of the chosen side ignore hostile aircraft that are above the height limit or faster than the speed limit, so they do not shoot at them, and they stay on their waypoints. An aircraft that is low and slow, such as a landing helicopter, is a normal target. Groups with an exempt classname and crews of Smarter AA guns are not touched. Works on editor-placed and spawned groups that stay on the server. If rw_import.txt has an ignoreAircraft settings section, it replaces all of these values.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_EldestSon
    class RW_Core_EldestSon: Module_F {
        scope = 2;
        displayName = "Eldest Son";
        category = "RW_Core";
        function = "RW_fnc_moduleEldestSon";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_SIDE(Side,Target side,"Soldiers of this side can detonate from sabotaged ammunition.","""east""")
            RW_A_NUM(ChancePerItem,Chance per item,"Percent added to the supply chance for each rigged round planted. From 0.1 to 10.",1)
            RW_A_NUM(MaxChance,Maximum chance,"Highest supply chance. From 1 to 100.",5)
            RW_A_STR(Items,Rigged rounds,"Magazine classnames that count as rigged rounds. Separate with spaces or new lines.","""rw_inv_eldest_son_rounds""")
            RW_A_BOOL(Debug,Debug,"Log plants and detonations to the server RPT.",false)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Place one per mission. Players plant rigged rounds on a dead soldier of the target side or into a container outside every Home Base exclusion area. Each round raises the chance that an enemy who appears later detonates the first time he fires a rifle or pistol. The chance is reported and the next import can send it back. If rw_import.txt has an eldestSon settings section it replaces all of these values.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_PsychWarfare
    class RW_Core_PsychWarfare: Module_F {
        scope = 2;
        displayName = "Psychological Warfare";
        category = "RW_Core";
        function = "RW_fnc_modulePsychWarfare";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_SIDE(Side,Target side,"Soldiers of this side lose courage and commanding as cards are planted.","""east""")
            RW_A_NUM(MinThreshold,Minimum cards,"Planted cards required before courage and commanding drop. The drop starts on this card. Minimum 1.",3)
            RW_A_NUM(ReductionPerItem,Reduction per card,"Percent removed from courage and commanding for each card from the threshold down to the floor. From 0.1 to 100.",10)
            RW_A_NUM(FloorPercent,Skill floor,"Lowest courage and commanding can fall as a percent of the configured skill. From 0 to 100.",25)
            RW_A_STR(Items,Death cards,"Magazine or item classnames that count as a death card. Separate with spaces or new lines.","""rw_inv_card_1_ace rw_inv_card_1_jsar rw_inv_card_1_seal_1 rw_inv_card_1_seal_2""")
            RW_HEADING(HeadingReadings,Readings)
            RW_A_STR(ReadingDormant,Dormant,"Shown to the planting side while the enemy is unaffected.","""The enemy has not noticed your unit yet.""")
            RW_A_STR(ReadingRattled,Rattled,"Shown to the planting side once courage and commanding have started to fall.","""The jungle carries rumors faster than the radios do.""")
            RW_A_STR(ReadingBroken,Broken,"Shown to the planting side when courage and commanding have reached the floor.","""The enemy fears the Men with Green Faces.""")
            RW_A_BOOL(Debug,Debug,"Log each accepted card to the server RPT.",false)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Place one per mission. Players leave a death card on a dead soldier of the target side outside every Home Base exclusion area. A body counts once. After the minimum number of cards that side's courage and commanding fall with each further card down to a floor. Aim is unchanged. The planted count is reported and the next import can send it back. If rw_import.txt has a psychWarfare settings section it replaces all of these values.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_Radio
    class RW_Core_Radio: Module_F {
        scope = 2;
        displayName = "Radio";
        category = "RW_Core";
        function = "RW_fnc_moduleRadio";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingTeam,Team net)
            RW_A_STR(TeamRadios,Team radios,"Radio classnames that use a battery and can draw a reaction patrol. Separate with commas or new lines.","""ACRE_PRC77""")
            RW_A_BOOL(EnableBattery,Battery,"Talk time drains the battery. At empty the radio switches off.",true)
            RW_A_NUM(BatteryCapacity,Battery life,"Seconds of talk time in a fresh battery.",360)
            RW_A_NUM(DrainRate,Drain rate,"Talk time is multiplied by this. 1 uses one second of battery per second of talk.",1)
            RW_A_STR(BatteryItems,Battery items,"Item classnames a player can fit in place of a drained battery. Empty means the battery cannot be replaced. Separate with commas or new lines.","""rw_inv_prc77_battery""")
            RW_A_NUM(LowBatteryWarning,Low battery warning,"Percent left at which each later call warns the player. 0 warns only when empty.",20)
            RW_A_BOOL(EnablePatrol,Reaction patrol,"A group is sent toward the speaker each time that group has talked for the interval. Off by default.",false)
            RW_A_NUM(PatrolInterval,Patrol interval,"Seconds of talk time for one group between patrols.",300)
            RW_A_STR(PatrolClassnames,Patrol classnames,"Infantry classnames. The first one always leads. Empty turns patrols off. Separate with commas or new lines.","""O_hssn_pavn65_scout_type56 O_hssn_pavn65_scout_type56 O_hssn_pavn65_scout_type56""")
            RW_A_SIDE(PatrolSide,Patrol side,"Side of the reaction patrol.","""east""")
            RW_A_NUM(PatrolMin,Minimum patrol size,"",4)
            RW_A_NUM(PatrolMax,Maximum patrol size,"",8)
            RW_A_NUM(PatrolDistance,Patrol distance,"Meters from the speaker to the spawn point.",250)
            RW_A_NUM(MaxPatrols,Maximum patrols,"Live reaction patrols at once. Further talk does not spawn another until one is wiped out.",4)

            RW_HEADING(HeadingSurvival,Survival set)
            RW_A_STR(SurvivalRadios,Survival radios,"Radio classnames with no battery. One long call sends hunters after that player. Separate with commas or new lines.","""ACRE_SEM52SL""")
            RW_A_NUM(TransmissionThreshold,Call length,"Seconds one call must last before hunters are sent.",3)
            RW_A_NUM(Cooldown,Cooldown,"Seconds before the same player can be hunted again.",300)
            RW_A_SIDE(TargetSide,Target side,"Only this side is hunted for a long call on a survival radio.","""west""")
            RW_A_STR(HunterClassnames,Hunter classnames,"Infantry classnames. The first one always leads. Empty means a long call sends nobody. Separate with commas or new lines.","""O_hssn_pavn65_scout_type56 O_hssn_pavn65_scout_type56 O_hssn_pavn65_scout_type56""")
            RW_A_SIDE(HunterSide,Hunter side,"Side of the hunters.","""east""")
            RW_A_NUM(HunterMin,Minimum hunters,"",2)
            RW_A_NUM(HunterMax,Maximum hunters,"",4)
            RW_A_NUM(SpawnDistance,Spawn distance,"Meters from the call to the hunter spawn point. Minimum 50.",200)
            RW_A_NUM(MaxHunters,Maximum hunter groups,"Live hunter groups at once. Further calls do nothing until one is wiped out.",4)
            RW_A_NUM(SoundInterval,Sound interval,"Seconds between a whistle or a short radio call. 0 for silence. Players hear them out to 300 m.",30)

            RW_HEADING(HeadingShared,Shared)
            RW_A_STR(ExemptGroups,Exempt groups,"A group whose name contains one of these skips the battery and reaction patrols. Survival radios still send hunters. Separate with commas or new lines.","""FLIGHT""")
            RW_A_STR(QuietPrefix,Quiet marker prefix,"A map marker whose name contains this is a quiet zone. Talk there still drains the battery and does not send a patrol or hunters. Empty for no quiet zones.","""NO_RADIO_""")
            RW_A_NUM(QuietRadius,Quiet radius,"Meters around each quiet marker. Not the size the marker is drawn at.",500)
            RW_A_BOOL(Debug,Debug,"Log calls to the server RPT and draw each live patrol and hunt for admins. Also logs duplicated ACRE radio IDs.",false)
            RW_INTEL_DROPS_DEF(20,"""O_hssn_pavn65_scout_type56 O_hssn_pavn65_scout_type56 O_hssn_pavn65_scout_type56""")

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Place one per mission. Team radios drain a battery and can send a reaction patrol after enough talk time. Survival radios have no battery: one long call sends hunters who follow that player. Needs ACRE. If it is not loaded this module does nothing. Nothing is drawn on the map for players. If rw_import.txt has a radio settings section it replaces all of these values. Battery levels in that section are restored.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_Weather
    class RW_Core_Weather: Module_F {
        scope = 2;
        displayName = "Time, Date & Weather";
        category = "RW_Core";
        function = "RW_fnc_moduleWeather";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            class DefaultWeather: Combo {
                property = RW_PROP(DefaultWeather);
                displayName = "Default weather";
                tooltip = "Weather applied a few seconds after mission start.";
                typeName = "STRING";
                defaultValue = """clear""";
                class Values {
                    class Clear { name = "Clear"; value = "clear"; };
                    class Overcast { name = "Overcast"; value = "overcast"; };
                    class LightRain { name = "Light rain"; value = "lightrain"; };
                    class Thunderstorm { name = "Thunderstorm"; value = "thunderstorm"; };
                    class Fog { name = "Fog"; value = "fog"; };
                    class DenseFog { name = "Dense fog"; value = "densefog"; };
                };
            };
            RW_A_NUM(TransitionTime,Transition time,"Seconds for the weather to change. 0 applies it at once.",30)
            RW_HEADING(HeadingClock,Date and time)
            RW_A_STR(DefaultDate,Default date,"Calendar date applied a few seconds after mission start. Write it as YYYY-MM-DD (for example 1968-01-31). Leave empty or 'none' to keep the mission date.","""none""")
            RW_A_STR(DefaultTime,Default time,"Clock applied with the default weather. A 24-hour clock written HH:MM (for example 05:30) or a preset: dawn 05:00 / morning 08:00 / noon 12:00 / afternoon 15:00 / dusk 19:00 / night 22:00 / midnight 00:00. Leave empty or 'none' to keep the mission time.","""none""")
            RW_A_BOOL(EnableTimeControl,Time control,"Adds time of day choices to the synced objects.",true)
            RW_A_BOOL(AdminOnly,Admin only,"Only a logged-in admin may change the weather from the synced objects.",true)
            RW_A_BOOL(Debug,Debug,"Log weather and clock changes to the server RPT.",false)
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Sets the mission weather and optionally the calendar date and time of day. Sync objects to this module to give them an ACE menu that changes the weather. Place one. If rw_import.txt has a weather settings section it replaces these values. The export reports the date, time and weather under the ID 'weather' so the backend can carry them into the next cycle. The synced objects stay an Eden concern.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_SideChat
    class RW_Core_SideChat: Module_F {
        scope = 2;
        displayName = "Side Chat Control";
        category = "RW_QOL";
        function = "RW_fnc_moduleSideChat";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingTextEast,Text OPFOR)
            RW_SC_CHANNELS(TextEast)
            RW_HEADING(HeadingTextWest,Text BLUFOR)
            RW_SC_CHANNELS(TextWest)
            RW_HEADING(HeadingTextIndependent,Text Independent)
            RW_SC_CHANNELS(TextIndependent)
            RW_HEADING(HeadingTextCivilian,Text Civilian)
            RW_SC_CHANNELS(TextCivilian)

            RW_HEADING(HeadingMarkersEast,Markers OPFOR)
            RW_SC_CHANNELS(MarkersEast)
            RW_HEADING(HeadingMarkersWest,Markers BLUFOR)
            RW_SC_CHANNELS(MarkersWest)
            RW_HEADING(HeadingMarkersIndependent,Markers Independent)
            RW_SC_CHANNELS(MarkersIndependent)
            RW_HEADING(HeadingMarkersCivilian,Markers Civilian)
            RW_SC_CHANNELS(MarkersCivilian)

            RW_HEADING(HeadingVoiceEast,Voice OPFOR)
            RW_SC_CHANNELS(VoiceEast)
            RW_HEADING(HeadingVoiceWest,Voice BLUFOR)
            RW_SC_CHANNELS(VoiceWest)
            RW_HEADING(HeadingVoiceIndependent,Voice Independent)
            RW_SC_CHANNELS(VoiceIndependent)
            RW_HEADING(HeadingVoiceCivilian,Voice Civilian)
            RW_SC_CHANNELS(VoiceCivilian)

            RW_HEADING(HeadingDebug,Debug)
            RW_A_BOOL(Debug,Debug,"Log blocked channels to the RPT.",false)
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Place one per mission. A checked box stops that side from sending vanilla text, map markers or voice on that channel. ACRE is not affected. If rw_import.txt has a sideChat settings section it replaces all of these values.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_CovertDisguise
    class RW_Core_CovertDisguise: Module_F {
        scope = 2;
        displayName = "Covert Disguise";
        category = "RW_Systems";
        function = "RW_fnc_moduleCovertDisguise";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            // Written out because the classname list contains commas, which the attribute macros treat as argument breaks.
            class Headgear: Edit {
                property = "RW_Core_CovertDisguise_Headgear";
                displayName = "Headgear";
                tooltip = "Headgear classnames that make the wearer pass as a civilian. Separate with commas or new lines.";
                typeName = "STRING";
                defaultValue = """seal_vc_1_a,seal_vc_2_a,seal_vc_2_b,vn_c_conehat_01,vn_c_conehat_02""";
            };
            RW_A_NUM(Cooldown,Cooldown,"Seconds after a shot or after being recognised before the headgear can disguise the player again.",300)
            RW_A_BOOL(CloseCheck,Close check,"A hostile unit within the close distance who has spotted the player blows the disguise.",true)
            RW_A_NUM(CloseDistance,Close distance,"Meters. A hostile unit this close blows the disguise once he knows about the player.",10)
            RW_A_BOOL(Debug,Debug,"Log disguise changes to the RPT of each player.",false)
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Place one per mission. A player wearing one of the listed headgear counts as a civilian and enemy AI ignore him. Taking it off drops the disguise. Firing or being recognised up close drops it and the headgear must be put on again after the cooldown. Disguised players still spawn enemy sites but ambushes and detection skip them. If rw_import.txt has a covertDisguise settings section it replaces all of these values.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_AreaArsenal
    class RW_Core_AreaArsenal: Module_F {
        scope = 2;
        displayName = "Area Arsenal";
        category = "RW_Core";
        function = "RW_fnc_moduleAreaArsenal";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(AreaArsenalId,ID,"Names this arsenal. Leave empty to use the 8-digit grid of the module. The name must be unique across every RW system.","""""")
            RW_A_BOOL(Debug,Debug,"Log the setup to the server RPT and draw the area on the debug map. Admins show the markers with the rwdebug chat command or the ACE menu.",false)
            RW_HEADING(HeadingArea,Area)
            RW_A_NUM(Width,Width,"Meters across the module. The area is centred on the module and turns with it.",50)
            RW_A_NUM(Length,Length,"Meters along the direction the module faces.",50)
            RW_A_NUM(Height,Height,"Meters above the module. Players below the module are outside it.",25)
            RW_HEADING(HeadingAccess,Access)
            RW_A_STR(AllowedClassnames,Allowed classnames,"Unit classnames that may open this arsenal. Empty allows every player. Separate with spaces or new lines.","""""")
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Players inside the area get an ACE self-action that opens the arsenal on the synced object. Sync exactly one ammo box. Its cargo is used, or its virtual arsenal when one was added. An empty classname list allows every player. Arsenals can also be created from rw_import.txt with areaArsenal instructions, which name the box with referenceObject.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_JIP
    class RW_Core_JIP: Module_F {
        scope = 2;
        displayName = "JIP";
        category = "RW_Core";
        function = "RW_fnc_moduleJIP";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(JIPId,ID,"Names this area. Leave empty to use the 8-digit grid of the module. The name must be unique across every RW system.","""""")
            RW_A_BOOL(Debug,Debug,"Log the setup and each teleport to the server RPT and draw the area on the debug map. Admins show the markers with the rwdebug chat command or the ACE menu.",false)
            RW_HEADING(HeadingArea,Area)
            RW_A_NUM(Width,Width,"Meters across the module. The area is centred on the module and turns with it.",100)
            RW_A_NUM(Length,Length,"Meters along the direction the module faces.",100)
            RW_A_NUM(Height,Height,"Meters above the module. Players below the module are outside it.",25)
            RW_HEADING(HeadingGrace,Join grace)
            RW_A_BOOL(GraceEnabled,Join grace,"Every player may teleport from anywhere for a short time after joining. The window restarts on each connect. If areas disagree grace stays on for the longest window.",true)
            RW_A_NUM(GraceTime,Grace time,"Real seconds after joining. 0 closes the window.",120)
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Players inside the area can teleport to their group leader. A leader goes to a random living member. For the grace window after each connect they can do it from anywhere. The server checks the request before anyone is moved. Areas can also be created from rw_import.txt with jip instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_HomeBase
    class RW_Core_HomeBase: Module_F {
        scope = 2;
        displayName = "Home Base";
        category = "RW_Core";
        function = "RW_fnc_moduleHomeBase";
        functionPriority = 0;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(HomeBaseId,ID,"Names this base. Leave empty to use the 8-digit grid of the module. The name must be unique across every RW system.","""""")
            RW_A_BOOL(Debug,Debug,"Log the setup to the server RPT and draw the cylinders on the debug map. Admins show the markers with the rwdebug chat command or the ACE menu.",false)
            RW_HEADING(HeadingArea,Area)
            RW_A_NUM(TurnInRadius,Turn-in radius,"Meters around the module where a handcuffed HVT or prisoner counts as turned in. Minimum 5.",50)
            RW_A_NUM(ExclusionRadius,Exclusion radius,"Meters around the module where RW systems pick no spawn spots and a radio call sends no patrol or hunters and nobody leaves footprints. Minimum 0.",500)
            RW_A_NUM(Height,Height,"Meters above the module. Units below the module are outside both cylinders.",50)
            RW_HEADING(HeadingRations,ACE Field Rations)
            RW_A_BOOL(DisableRations,Disable rations,"On: players inside the exclusion radius do not get hungry or thirsty. Their food and water stay where they are and are not refilled. Outside the base rations work as normal. The Player Options class exemption still applies everywhere.",true)
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "A base centred on this module. A handcuffed HVT or prisoner inside the turn-in radius is extracted. A radio call inside the exclusion radius still drains the battery and does not send a patrol or hunters, and nobody leaves footprints there for trackers. RW systems pick no spawn spots of their own inside the exclusion radius: no civilians, traps, animals or reinforcements appear there. An objective, camp, patrol area or similar instruction placed inside it is moved just outside with a warning. Routes go round it and RW units found inside are sent back out except Mounted QRF and Reinforcements and prisoners. With Disable rations on (the default) players inside the exclusion radius do not get hungry or thirsty. Sync an object so players can turn intel in there with ACE. Bases can also be created from rw_import.txt with homeBase instructions, which name that object with referenceObject.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_Spectator
    class RW_Core_Spectator: Module_F {
        scope = 2;
        displayName = "ACE Spectator";
        category = "RW_Core";
        function = "RW_fnc_moduleSpectator";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(SpectatorId,ID,"Names this terminal. Leave empty to use the 8-digit grid of the module. The name must be unique across every RW system.","""""")
            RW_A_BOOL(Debug,Debug,"Log each use to the server RPT and mark the object on the debug map. Admins show the markers with the rwdebug chat command or the ACE menu.",false)
            RW_A_STR(ActionText,Action text,"Text on the ACE action.","""Enter Spectator""")
            RW_HEADING(HeadingCamera,Camera)
            RW_A_BOOL(AllowFreeCam,Free camera,"The free camera can go anywhere.",false)
            RW_A_BOOL(AllowFirstPerson,First person,"View through a unit.",true)
            RW_A_BOOL(AllowThirdPerson,Third person,"View from behind a unit.",true)
            RW_HEADING(HeadingVision,Vision)
            RW_A_BOOL(AllowNVG,Night vision,"Night vision in spectator.",false)
            RW_A_BOOL(AllowThermal,Thermal,"Thermal vision in spectator.",false)
            RW_HEADING(HeadingLimits,Limits)
            RW_A_BOOL(RestrictToOwnSide,Own side only,"The player can only spectate their own side.",true)
            RW_A_BOOL(PlayersOnly,Players only,"AI units are hidden. The list is taken when the player enters.",true)
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Sync exactly one object. Players use it to enter ACE spectator with the camera and vision limits set here. Esc leaves and the previous spectator filters are restored. This is not the camera used when a player dies. Terminals can also be created from rw_import.txt with spectator instructions, which name the object with object.";
        };
    };
#undef RW_MODULE

// Rope endpoints. A helicopter is the only class ropeCreate will reliably attach, which is the same trick ACE
// refuel uses. The parents are forward declarations so this does not replace the real Air or Helicopter classes.
class Helicopter_Base_F;
class RW_sb_Helper: Helicopter_Base_F {
    scope = 1;
    scopeCurator = 0;
    displayName = "STABO Helper";
    author = "RW";
    model = "\A3\Weapons_f\empty";
    armor = 999999;
    destrType = "DestructNo";
    transportSoldier = 0;
    class HitPoints {};
    class Turrets {};
    class TransportItems {};
};
class ThingX;
class RW_sb_Harness: ThingX {
    scope = 1;
    scopeCurator = 0;
    displayName = "STABO Harness";
    author = "RW";
    model = "\A3\Weapons_f\empty";
    destrType = "DestructNo";
};

#define RW_MODULE RW_Core_Stabo
    class RW_Core_Stabo: Module_F {
        scope = 2;
        displayName = "STABO";
        category = "RW_Core";
        function = "RW_fnc_moduleStabo";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(StaboId,ID,"Names this module. Leave empty to use the 8-digit grid of the module. The name must be unique across every RW system.","""""")
            RW_A_BOOL(Debug,Debug,"Log the rope to the server RPT and mark the helicopter on the debug map. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingRope,Rope)
            RW_A_STR(AnchorClass,Anchor classname,"Vehicle or item classname placed where the rope meets the ground. An item such as a vest is shown on the ground. Anything else uses the sandbag.","""vn_b_vest_anzac_07""")
            RW_A_NUM(RopeLength,Rope length,"Meters of rope paid out. Minimum 5.",10)
            RW_A_NUM(BreakDistance,Break distance,"Flying this far from the anchor hoists everyone clipped in. Minimum is the rope length.",15)

            RW_HEADING(HeadingHeight,Drop altitude)
            RW_A_NUM(MinHeight,Minimum altitude,"Lowest altitude above the ground where the crew can drop the rope.",3)
            RW_A_NUM(MaxHeight,Maximum altitude,"Highest altitude above the ground where the crew can drop the rope.",35)

            RW_HEADING(HeadingClip,Clipping in)
            RW_A_NUM(SearchRadius,Search radius,"Meters. A player can attach an unconscious unit or a bodybag when a dropped rope is inside this range.",50)
            RW_A_NUM(AttachDistance,Attach distance,"Meters from the anchor a player can clip in. Minimum 1.",6)
            RW_A_NUM(DetachDistance,Detach distance,"A clipped-in player who walks farther than this from the anchor is unhooked. Never shorter than the attach distance.",8)
            RW_A_NUM(MaxAttachments,Max on the rope,"Most people and bodybags on one rope. Minimum 1.",8)

            RW_HEADING(HeadingGround,Ground request)
            RW_A_NUM(GroundRadius,Ground radius,"Horizontal meters. A player on foot can ask a friendly AI pilot inside this distance.",50)
            RW_A_NUM(GroundMinHeight,Minimum height above the player,"The helicopter must be at least this many meters above the player.",5)
            RW_A_NUM(GroundMaxHeight,Maximum height above the player,"The helicopter must be no higher than this many meters above the player.",50)

            RW_HEADING(HeadingHoist,Hoist)
            RW_A_NUM(HoistTime,Hoist time,"Seconds after the rope is raised before everyone is pulled into the cabin. The crew can pull up sooner. Minimum 5.",20)
            RW_A_NUM(ReleaseHeight,Release height,"Meters above the ground. The crew can release people still on the rope only at or below this height.",8)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Sync the helicopters that can drop a STABO rope. The crew or a player on foot talking to a friendly AI pilot drops the rope. Players clip in at the anchor and other players can attach an unconscious unit or a bodybag. Raising the rope hangs them under the helicopter and then pulls them into the cabin. The crew can pull up early or release them while low. A destroyed helicopter drops everyone still on the rope. Helicopters can also be named from rw_import.txt with stabo instructions.";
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
            RW_A_BOOL(Debug,Debug,"Log the trigger and spawn to the server RPT and draw its debug map markers. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingUnits,Units)
            RW_A_STR(UnitClassnames,Unit classnames,"Infantry classnames. The first one always leads the group; the rest are picked at random. Separate with commas or new lines.","""O_hssn_pavn65_squadleader_type56 O_hssn_pavn65_antitank_rpg2_sks O_hssn_pavn65_asstgunner_b40_type56 O_hssn_pavn65_squadleader_k50m O_hssn_pavn65_machinegunner_dp27 O_hssn_pavn65_asstgunner_dp27_sks O_hssn_pavn65_squadleader_sks O_hssn_pavn65_grenadier_sks O_hssn_pavn65_rifleman_sks O_hssn_pavn65_squadleader_type56 O_hssn_pavn65_ammobearer O_hssn_pavn65_rifleman_type56""")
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
            class ActiveTime: Combo {
                property = RW_PROP(ActiveTime);
                displayName = "Active time";
                tooltip = "Day and night spawns in either light. Day waits until it is light. Night waits until it is dark. A patrol already walking keeps walking.";
                typeName = "STRING";
                defaultValue = """both""";
                class Values {
                    class Both { name = "Day and night"; value = "both"; };
                    class Day { name = "Day"; value = "day"; };
                    class Night { name = "Night"; value = "night"; };
                };
            };
            RW_A_SIDE(TriggerSide,Trigger side,"The patrol spawns when this side enters the trigger. This side is also the enemy that the patrol detects and whose kills it counts.","""west""")
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters.",500)
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Players higher than this do not count as on the ground. Aircraft use the air trigger radius instead.",20)
            RW_A_AIR("Meters. A player of the trigger side in a flying helicopter or plane this close spawns it at any height. 0 leaves aircraft out.")

            RW_HEADING(HeadingDetection,Detection)
            RW_A_NUM(DetectionThreshold,Detection threshold,"The patrol counts as having detected the enemy once it knows about one this well. The scale is 0 to 4; higher needs a clearer sighting.",1.5)
            RW_A_BOOL(DetectAI,Detect AI,"Off detects only players of the trigger side. On also detects their AI units. On costs more performance.",false)

            RW_HEADING(HeadingFootprints,Footprints)
            RW_A_BOOL(Footprints,Footprints,"The patrol leaves footprints that players can see within 30 m. They show best on bare ground and trails and are gone after 45 minutes. None on water or paved roads.",true)
            class Footwear: Combo {
                property = RW_PROP(Footwear);
                displayName = "Footwear";
                tooltip = "Auto: boots, or tire sandals or bare feet (50/50 per group) for a Viet Cong group.";
                typeName = "STRING";
                defaultValue = """auto""";
                class Values {
                    class Auto { name = "Auto"; value = "auto"; };
                    class Boot { name = "Boots"; value = "boot"; };
                    class Sandal { name = "Tire sandals"; value = "sandal"; };
                    class Bare { name = "Bare feet"; value = "bare"; };
                };
            };

            RW_HEADING(HeadingPerformance,Performance)
            RW_A_BOOL(DynamicSimulation,Use dynamic simulation,"Freeze the patrol while no player is near. The distance is the Dynamic Simulation setting in the Eden scenario attributes.",true)
            RW_A_BOOL(LambsReinforce,LAMBS reinforce,"Lets LAMBS Danger send this group to help nearby friendly groups in contact.",true)

            RW_INTEL_DROPS

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Spawns a patrol at this module's position when the trigger side comes near, and reports in the export whether it detected the enemy, how many it lost and killed, and the grids of its latest contacts. Patrols can also be created from rw_import.txt with areaPatrol instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_MobileAA
    class RW_Core_MobileAA: Module_F {
        scope = 2;
        displayName = "Mobile AA Crews";
        category = "RW_Objectives";
        function = "RW_fnc_moduleMobileAA";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(MobileAAId,ID,"Names this objective in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_BOOL(Debug,Debug,"Log the setup and the firing to the server RPT and draw its debug map markers. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingCrew,Crew)
            RW_A_SIDE(CrewSide,Crew side,"Side the crew fights for.","""east""")
            RW_A_STR(CrewClassnames,Crew classnames,"Infantry classnames for the crew. One man per classname and up to three. The first is the gunner. Separate with spaces or new lines.","""O_hssn_nlf68_gunner_dshkm O_hssn_nlf68_asstgunner_hmg""")
            RW_A_STR(GunClass,Gun classname,"Static weapon spawned at each firing position.","""vn_o_vc_static_dshkm_high_02""")

            RW_HEADING(HeadingFire,Fire)
            RW_A_NUM(SetupTime,Setup time,"Seconds the crew takes to set the gun up before it can fire.",30)
            RW_A_NUM(RelocateDelay,Relocate delay,"Seconds after the first shot from a position before the crew packs up and moves. They keep firing until then. Any shot counts.",30)
            RW_A_NUM(IdleMove,Idle move,"Seconds a gun that has not fired stays before the crew moves anyway. 0 keeps it there until it fires.",0)
            RW_A_NUM(PackTime,Pack time,"Seconds the crew takes to pack the gun before it moves.",30)

            RW_HEADING(HeadingMove,Movement)
            RW_A_NUM(MoveMin,Minimum move,"Meters. Closest a firing position may be to the module. Minimum 50.",200)
            RW_A_NUM(MoveMax,Maximum move,"Meters. Farthest a firing position may be from the module.",800)
            RW_A_NUM(HopMin,Minimum hop,"Meters. The next position is at least this far from the last one.",150)
            RW_A_NUM(ResumeTime,Resume time,"Seconds the crew keeps fighting a ground enemy before it moves again. The wait restarts while an enemy is still close.",120)
            RW_A_NUM(EngageRadius,Engage radius,"Meters. An enemy on the ground within this distance that the crew knows about makes them leave the gun and fight. Aircraft do not. Minimum 25.",150)

            RW_HEADING(HeadingSpawn,Spawning)
            RW_A_NUM(SpawnDelay,Spawn delay,"Seconds after mission start before the crew spawns.",0)
            RW_A_SIDE(TriggerSide,Enemy side,"The enemy the crew detects and whose kills it counts.","""west""")

            RW_HEADING(HeadingDetection,Detection)
            RW_A_NUM(DetectionThreshold,Detection threshold,"The crew counts as having seen an enemy once it knows about one this well. The scale is 0 to 4.",1.5)
            RW_A_BOOL(DetectAI,Detect AI,"Off detects only players of the enemy side. On also detects their AI units.",false)

            RW_INTEL_DROPS

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Objective. Spawns an AA gun crew at mission start that walks between firing positions around this module, sets up its gun and fires at the aircraft it detects. The first shot from a position gives it away: after the relocate delay the crew packs the gun and moves on, firing until then. Positions in the open are preferred. Smarter AA runs the gun when that module is placed. Under fire from the ground or when they see a ground enemy close they leave the gun and fight, then resume after the resume time. The last man alive stays on the gun if it is up. The objective is complete when the whole crew is dead. Reports rounds fired, positions, moves, guns lost, the aircraft fired at and shot down, and the crew detections, losses and kills. A crew eliminated in an earlier cycle is not spawned again. Objectives can also be created from rw_import.txt with mobileAA instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_StaticDefense
    class RW_Core_StaticDefense: Module_F {
        scope = 2;
        displayName = "Static Defense";
        category = "RW_Systems";
        function = "RW_fnc_moduleStaticDefense";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(StaticDefenseId,ID,"Names this defense in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_BOOL(Debug,Debug,"Log the setup and each gun spawn to the server RPT and draw its debug map markers. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingGuns,Guns)
            class Sites: Edit {
                property = RW_PROP(Sites);
                control = "EditMulti5";
                displayName = "Sites";
                tooltip = "A list with one entry per gun. An entry is an 8-digit grid such as ""03561310"", or [grid, direction, classname] with direction and classname optional, for example [""03561310"", 45, ""O_static_AA_F""]. Empty places one gun at the module facing the module direction.";
                typeName = "STRING";
                defaultValue = """""";
            };
            RW_A_STR(GunClassnames,Gun classnames,"Static weapon classnames. A site without its own classname gets one at random. Separate with commas or new lines.","""vn_o_nva_static_dshkm_high_02 vn_o_nva_static_zgu1_01 vn_o_nva_static_zpu4""")
            RW_A_SIDE(CrewSide,Crew side,"Side of the gun crews.","""east""")
            RW_A_STR(CrewClassnames,Crew classnames,"Infantry classnames. Each crew seat gets one at random. Empty uses the default crew of each gun. Separate with commas or new lines.","""O_hssn_pavn65_gunner_dshkm""")

            RW_HEADING(HeadingSite,Site)
            class Composition: Edit {
                property = RW_PROP(Composition);
                control = "EditMulti5";
                displayName = "Composition";
                tooltip = "Optional objects spawned around every gun such as sandbags or grass. Paste BIS_fnc_objectsGrabber output or a list of [classname, [x, y, z], direction] entries. Offsets are meters from the gun with the gun facing north. An entry of the gun class is where the gun goes; otherwise the gun is at the centre.";
                typeName = "STRING";
                defaultValue = """""";
            };
            RW_A_NUM(ClearRadius,Clear radius,"Meters around each gun where trees and bushes and rocks and walls are hidden when it spawns. Buildings are kept. 0 clears nothing.",20)
            RW_A_BOOL(DisableSimulation,Freeze dressing,"Disable simulation on every composition object except the gun. Saves performance. Frozen objects do not move or fall over.",true)

            RW_HEADING(HeadingSpawn,Spawning)
            class SpawnMode: Combo {
                property = RW_PROP(SpawnMode);
                displayName = "Spawn mode";
                tooltip = "Timer spawns every gun after the spawn delay. Trigger spawns each gun when the trigger side comes within the trigger radius of it. Detected spawns every gun one a second, nearest first, when a crew side unit within the spotter range of a gun spots a trigger side unit within the trigger radius of any gun and below the trigger height.";
                typeName = "STRING";
                defaultValue = """trigger""";
                class Values {
                    class Timer { name = "Timer"; value = "timer"; };
                    class Trigger { name = "Trigger"; value = "trigger"; };
                    class Detected { name = "Detected"; value = "detected"; };
                };
            };
            RW_A_SIDE(TriggerSide,Trigger side,"The side that spawns the guns. This side is also the enemy that the crews detect and whose kills they count.","""west""")
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters around each gun.",800)
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Players higher than this do not count as on the ground. In detected mode only units below this height are watched.",20)
            RW_A_AIR("Trigger mode only. Meters. A player of the trigger side in a flying helicopter or plane this close to a gun spawns it at any height. Detected mode still watches only units below the trigger height. 0 leaves aircraft out.")
            RW_A_NUM(SpawnDelay,Spawn delay,"Seconds after mission start before timer guns spawn.",0)
            RW_A_NUM(SafetyRadius,Safety radius,"Detected mode only. A gun with a trigger side unit this many meters from it is not spawned for the rest of the mission.",200)
            RW_A_NUM(SpotterRange,Spotter range,"Detected mode only. Meters. Only crew side units this close to a gun can spot for it. A sighting made farther away does not spawn the guns.",2000)

            RW_HEADING(HeadingDetection,Detection)
            RW_A_NUM(DetectionThreshold,Detection threshold,"How well the crew side must know about an enemy for it to count as spotted. The scale is 0 to 4; higher needs a clearer sighting. Also used for the contacts in the export.",1.5)
            RW_A_BOOL(DetectAI,Detect AI,"Off detects only players of the trigger side. On also detects their AI units. On costs more performance.",false)

            RW_INTEL_DROPS

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Spawns crewed static weapons at the listed grids. Crews never leave their guns and are not frozen by dynamic simulation so AA can engage aircraft at range. Reports in the export each gun's state (pending, manned, silenced, destroyed or skipped) and the crews' detections, losses and kills. Static defenses can also be created from rw_import.txt with staticDefense instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_Camp
    class RW_Core_Camp: Module_F {
        scope = 2;
        displayName = "Camp";
        category = "RW_Objectives";
        function = "RW_fnc_moduleCamp";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(CampId,ID,"Names this camp in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_BOOL(Debug,Debug,"Log the setup and spawn and alert to the server RPT and draw its debug map markers. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingSite,Site)
            class Composition: Edit {
                property = RW_PROP(Composition);
                control = "EditMulti5";
                displayName = "Composition";
                tooltip = "Paste composition data: BIS_fnc_objectsGrabber output, or a list of [classname, [x, y, z], direction] entries. Offsets are meters from the module with the camp facing north; z is height above ground. The camp turns with the module. Fires in it are lit and keep burning. Empty spawns a single campfire at the module.";
                typeName = "STRING";
                defaultValue = """""";
            };
            RW_A_NUM(ClearRadius,Clear radius,"Meters around the module where trees and bushes and rocks and walls are hidden when the camp spawns. Buildings are kept. 0 clears nothing.",10)
            RW_A_BOOL(DisableSimulation,Freeze dressing,"Disable simulation on every composition object except fires. Saves performance. Frozen objects do not move or fall over.",true)

            RW_HEADING(HeadingSentries,Sentries)
            RW_A_SIDE(SentrySide,Sentry side,"Side of the camp sentries.","""east""")
            RW_A_STR(SentryClassnames,Sentry classnames,"Infantry classnames. The first one always leads; the rest are picked at random. Without a valid classname the camp is skipped. Separate with commas or new lines.","""O_hssn_nlf68_scout_mat49_localforce O_hssn_nlf68_scout_mat49_localforce O_hssn_nlf68_squadleader_ak_localforce O_hssn_nlf68_squadleader_mat49_localforce O_hssn_nlf68_rifleman_m1garand_localforce O_hssn_nlf68_rifleman_m1carbine_localforce O_hssn_nlf68_squadleader_mat49_localforce O_hssn_nlf68_rifleman_m1carbine_localforce O_hssn_nlf68_rifleman_k98k_localforce""")
            RW_A_NUM(SentryMin,Minimum sentries,"At least 1.",2)
            RW_A_NUM(SentryMax,Maximum sentries,"",3)
            RW_A_NUM(SitRadius,Sit radius,"Meters from the module to where the sentries sit facing the fire.",3)
            RW_A_STR(SitAnimations,Sit animations,"Animation names the sentries sit in. Each gets one at random. Separate with commas or new lines.","""AmovPsitMstpSrasWrflDnon AmovPsitMstpSrasWrflDnon_WeaponCheck1 AmovPsitMstpSrasWrflDnon_WeaponCheck2 AmovPsitMstpSrasWrflDnon_Smoking""")

            RW_HEADING(HeadingSpawn,Spawning)
            class SpawnMode: Combo {
                property = RW_PROP(SpawnMode);
                displayName = "Spawn mode";
                tooltip = "Trigger spawns the camp when the trigger side comes near the module. Timer spawns it after the spawn delay.";
                typeName = "STRING";
                defaultValue = """trigger""";
                class Values {
                    class Trigger { name = "Trigger"; value = "trigger"; };
                    class Timer { name = "Timer"; value = "timer"; };
                };
            };
            RW_A_SIDE(TriggerSide,Trigger side,"The camp spawns when this side enters the trigger. This side is also the enemy the sentries detect and whose kills they count and who smells the camp.","""west""")
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters. Keep it beyond view of the camp so players do not see it appear.",500)
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Players higher than this do not count as on the ground and cannot smell the camp. Aircraft use the air trigger radius instead.",20)
            RW_A_AIR("Meters. A player of the trigger side in a flying helicopter or plane this close spawns it at any height. 0 leaves aircraft out.")
            RW_A_NUM(SpawnDelay,Spawn delay,"Seconds after mission start before a timer camp spawns.",0)

            RW_HEADING(HeadingDetection,Detection)
            RW_A_NUM(DetectionThreshold,Detection threshold,"The sentries stand up once they know about an enemy this well. The scale is 0 to 4; higher needs a clearer sighting. Also used for the contacts in the export.",1.5)
            RW_A_BOOL(DetectAI,Detect AI,"Off detects only players of the trigger side. On also detects their AI units. On costs more performance.",false)

            RW_OBJ_SMELL(150)

            RW_HEADING(HeadingPerformance,Performance)
            RW_A_BOOL(DynamicSimulation,Use dynamic simulation,"Freeze the sentries while no player is near. The distance is the Dynamic Simulation setting in the Eden scenario attributes.",true)

            RW_INTEL_DROPS_DEF(10,"""O_hssn_nlf68_scout_mat49_localforce O_hssn_nlf68_scout_mat49_localforce O_hssn_nlf68_squadleader_ak_localforce O_hssn_nlf68_squadleader_mat49_localforce O_hssn_nlf68_rifleman_m1garand_localforce O_hssn_nlf68_rifleman_m1carbine_localforce O_hssn_nlf68_squadleader_mat49_localforce O_hssn_nlf68_rifleman_m1carbine_localforce O_hssn_nlf68_rifleman_k98k_localforce""")
            RW_BAD_CIVI

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Spawns a small enemy camp at this module with sentries sitting around the fire. They stand up and fight when they spot the enemy or come under fire or lose one of their own. It can also hide bad civis who draw a pistol at close range, and a hit on one of them stands the sentries up. Players nearing it may smell the smoke first. Reports in the export whether it spawned and was alerted and the sentries' detections, losses and kills. Camps can also be created from rw_import.txt with camp instructions.";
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
            RW_A_BOOL(Debug,Debug,"Log the route and spawns to the server RPT and draw the route as a debug map marker. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingUnits,Units)
            RW_A_STR(UnitClassnames,Unit classnames,"Infantry classnames. The first one always leads the group; the rest are picked at random. Separate with commas or new lines.","""O_hssn_pavn65_squadleader_type56 O_hssn_pavn65_antitank_rpg2_sks O_hssn_pavn65_asstgunner_b40_type56 O_hssn_pavn65_squadleader_k50m O_hssn_pavn65_machinegunner_dp27 O_hssn_pavn65_asstgunner_dp27_sks O_hssn_pavn65_squadleader_sks O_hssn_pavn65_grenadier_sks O_hssn_pavn65_rifleman_sks O_hssn_pavn65_squadleader_type56 O_hssn_pavn65_ammobearer O_hssn_pavn65_rifleman_type56""")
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
            RW_A_BOOL(Cached,Cached,"On keeps the patrol walking its route as data while no player is near. It sets off at mission start and comes onto the map when the trigger side is within the trigger radius of where it is. Spawn mode is not used.",true)
            RW_A_NUM(CachedSpeed,Cached speed,"km/h the patrol walks while it is off the map.",4)
            class SpawnMode: Combo {
                property = RW_PROP(SpawnMode);
                displayName = "Spawn mode";
                tooltip = "Trigger spawns when the trigger side comes near the module. Timer spawns after the spawn delay. Not used when Cached is on.";
                typeName = "STRING";
                defaultValue = """trigger""";
                class Values {
                    class Trigger { name = "Trigger"; value = "trigger"; };
                    class Timer { name = "Timer"; value = "timer"; };
                };
            };
            class ActiveTime: Combo {
                property = RW_PROP(ActiveTime);
                displayName = "Active time";
                tooltip = "Day and night spawns in either light. Day waits until it is light. Night waits until it is dark. A patrol already walking keeps walking.";
                typeName = "STRING";
                defaultValue = """both""";
                class Values {
                    class Both { name = "Day and night"; value = "both"; };
                    class Day { name = "Day"; value = "day"; };
                    class Night { name = "Night"; value = "night"; };
                };
            };
            RW_A_SIDE(TriggerSide,Trigger side,"The patrol spawns when this side enters the trigger. This side is also the enemy that the patrol detects and whose kills it counts.","""west""")
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters. With Cached on it is measured from the patrol and the patrol leaves the map again 200 m further out.",500)
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Players higher than this do not count as on the ground. Aircraft use the air trigger radius instead.",20)
            RW_A_AIR("Meters. A player of the trigger side in a flying helicopter or plane this close spawns it at any height and keeps it on the map until 200 meters further out. 0 leaves aircraft out.")
            RW_A_NUM(SpawnDelay,Spawn delay,"Seconds after mission start before a timer or cached patrol sets off.",0)
            RW_A_BOOL(Repeat,Repeat,"Keep spawning new patrols. Each waits until fewer than the maximum are alive and then the repeat interval. In trigger mode the trigger is armed again.",false)
            RW_A_NUM(RepeatInterval,Repeat interval,"Seconds.",600)
            RW_A_NUM(MaxActive,Maximum alive,"Patrols from this module alive at the same time.",1)

            RW_HEADING(HeadingDetection,Detection)
            RW_A_NUM(DetectionThreshold,Detection threshold,"The patrol counts as having detected the enemy once it knows about one this well. The scale is 0 to 4; higher needs a clearer sighting.",1.5)
            RW_A_BOOL(DetectAI,Detect AI,"Off detects only players of the trigger side. On also detects their AI units. On costs more performance.",false)

            RW_HEADING(HeadingBreaks,Breaks)
            RW_A_BOOL(Breaks,Breaks,"While a player of the trigger side is close the patrol may stop for a lunch break or a class or a smoke break. The men stop and take their places until the time is up or contact breaks it up. Smoke breaks need the Glass mod and are skipped without it.",true)
            RW_A_NUM(BreakChance,Break chance,"Percent chance that the patrol stops each time a player of the trigger side comes within the break distance. It rolls again only after every player has moved back out.",20)
            RW_A_NUM(BreakRadius,Break distance,"Meters from the patrol leader. The patrol never stops while no player is this close.",75)
            RW_A_NUM(BreakCooldown,Break cooldown,"Seconds after a break before the patrol can stop again.",1800)
            RW_A_NUM(LunchMin,Minimum lunch,"Seconds.",240)
            RW_A_NUM(LunchMax,Maximum lunch,"Seconds.",480)
            RW_A_NUM(ClassMin,Minimum class,"Seconds. A class needs at least 3 men and is never held at night.",180)
            RW_A_NUM(ClassMax,Maximum class,"Seconds.",360)
            RW_A_NUM(SmokeMin,Minimum smoke break,"Seconds. The men stand in a circle and smoke with one or two off to the side looking out. Needs the Glass mod.",180)
            RW_A_NUM(SmokeMax,Maximum smoke break,"Seconds. A Glass cigarette lasts about 5 minutes.",360)

            RW_HEADING(HeadingFootprints,Footprints)
            RW_A_BOOL(Footprints,Footprints,"The patrol leaves footprints that players can see within 30 m. With Cached on it leaves them while it walks off the map too. They show best on bare ground and trails and are gone after 45 minutes. None on water or paved roads.",true)
            class Footwear: Combo {
                property = RW_PROP(Footwear);
                displayName = "Footwear";
                tooltip = "Auto: boots, or tire sandals or bare feet (50/50 per group) for a Viet Cong group.";
                typeName = "STRING";
                defaultValue = """auto""";
                class Values {
                    class Auto { name = "Auto"; value = "auto"; };
                    class Boot { name = "Boots"; value = "boot"; };
                    class Sandal { name = "Tire sandals"; value = "sandal"; };
                    class Bare { name = "Bare feet"; value = "bare"; };
                };
            };

            RW_HEADING(HeadingPerformance,Performance)
            RW_A_BOOL(DynamicSimulation,Use dynamic simulation,"Freeze the patrol while no player is near. The distance is the Dynamic Simulation setting in the Eden scenario attributes. Not used when Cached is on.",true)
            RW_A_BOOL(LambsReinforce,LAMBS reinforce,"Lets LAMBS Danger send this group to help nearby friendly groups in contact.",true)

            RW_INTEL_DROPS

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Spawns a patrol that walks the trail nearest to this module, either out and back or around a loop, and reports in the export whether it detected the enemy, how many it lost and killed, and the grids of its latest contacts. Patrols can also be created from rw_import.txt with footPatrol instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_NearAmbush
    class RW_Core_NearAmbush: Module_F {
        scope = 2;
        displayName = "Near Ambush";
        category = "RW_Systems";
        function = "RW_fnc_moduleNearAmbush";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(AmbushId,ID,"Names this ambush site in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_SIDE(TargetSide,Ambusher side,"Side of the spawned ambushers.","""east""")
            RW_A_SIDE(TriggerSide,Trigger side,"Players of this side on foot spring the ambush. This side is also the enemy that the ambushers detect and whose kills they count.","""west""")
            RW_A_NUM(ActivationChance,Activation chance,"Percent chance from 0 to 100 that this site is armed this mission. It is rolled once at mission start.",50)
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters. The ambush is laid out ahead of the first player on foot who comes this close. Minimum 50.",150)
            RW_A_BOOL(Debug,Debug,"Log the ambush to the server RPT and draw the site and line as debug map markers. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingUnits,Units)
            RW_A_STR(UnitClassnames,Unit classnames,"Infantry classnames for the ambush line. Each slot is picked at random. Separate with commas or new lines.","""O_hssn_nlf68_scout_mat49_regionalforce O_hssn_nlf68_scout_mat49_regionalforce O_hssn_nlf68_scout_mat49_regionalforce""")
            RW_A_STR(AutoRifleClassnames,Automatic rifleman classnames,"Infantry classnames. When set one slot in the line is one of these and he opens with a burst over the heads of the ambushed group. Empty for none. Separate with commas or new lines.","""O_hssn_nlf68_machinegunner_dp27_localforce O_hssn_nlf68_machinegunner_bar_localforce""")
            RW_A_NUM(MinGroupSize,Minimum group size,"",4)
            RW_A_NUM(MaxGroupSize,Maximum group size,"",6)
            RW_A_STR(TripFlareClassname,Trip flare classname,"Mine class set off at the feet of the ambushed group leader to signal a night ambush. Empty whistles at night as by day.","""ACE_FlareTripMineRed""")

            RW_HEADING(HeadingDetection,Detection)
            RW_A_NUM(DetectionThreshold,Detection threshold,"The ambushers count as having detected the enemy once they know about one this well. The scale is 0 to 4; higher needs a clearer sighting.",1.5)
            RW_A_BOOL(DetectAI,Detect AI,"Off detects only players of the trigger side. On also detects their AI units. On costs more performance.",false)

            RW_INTEL_DROPS

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "An ambush site. When a player of the trigger side on foot comes near, a prone line of ambushers appears ahead of him, either across his path or alongside it, and holds fire until the players walk into it or fire near it. It signals with a whistle by day or a trip flare at night, then opens fire. If the players leave first it despawns and waits again. Reports in the export whether it sprang, how, and its losses, kills and contacts. Sites can also be created from rw_import.txt with nearAmbush instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_WaterwayAmbush
    class RW_Core_WaterwayAmbush: Module_F {
        scope = 2;
        displayName = "Waterway Ambush";
        category = "RW_Systems";
        function = "RW_fnc_moduleWaterwayAmbush";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(AmbushId,ID,"Names this ambush site in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_SIDE(TargetSide,Ambusher side,"Side of the spawned ambushers.","""east""")
            RW_A_SIDE(TriggerSide,Trigger side,"Players of this side in a boat or wading in the river spring the ambush. A player on the bank springs it only by coming within 15 m of an ambusher. This side is also the enemy the ambushers detect and whose kills they count.","""west""")
            RW_A_NUM(ActivationChance,Activation chance,"Percent chance from 0 to 100 that this site is armed this mission. It is rolled once at mission start.",50)
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters. The line is already on the bank. The first boat or wading player of the trigger side within this distance spawns it. Minimum 100.",350)
            RW_A_BOOL(Debug,Debug,"Log the ambush to the server RPT and draw the site and line as debug map markers. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingUnits,Units)
            RW_A_STR(UnitClassnames,Unit classnames,"Infantry classnames for the ambush line. Each slot is picked at random. Separate with commas or new lines.","""O_hssn_nlf68_scout_mat49_regionalforce O_hssn_nlf68_scout_mat49_regionalforce O_hssn_nlf68_scout_mat49_regionalforce""")
            RW_A_STR(AutoRifleClassnames,Automatic rifleman classnames,"Infantry classnames. When set one slot in the line is one of these and he opens with a burst over the boats. Empty for none. Separate with commas or new lines.","""O_hssn_nlf68_machinegunner_dp27""")
            RW_A_STR(B40Classname,B40 classname,"Infantry classname of the B40 gunner. When set and the chance roll succeeds one slot is this class and he fires at the lead boat. Empty for none.","""O_hssn_nlf68_antitank_rpg2_pps43""")
            RW_A_NUM(B40Chance,B40 chance,"Percent chance from 0 to 100 that the B40 gunner is in the line. Rolled once when the site is created.",50)
            RW_A_NUM(MinGroupSize,Minimum group size,"",4)
            RW_A_NUM(MaxGroupSize,Maximum group size,"",6)
            RW_A_STR(FlareClassname,Flare classname,"Ammo class fired over the river at night or a mine class set off on the bank. Empty whistles at night as by day.","""ACE_FlareTripMineRed""")

            RW_HEADING(HeadingDetection,Detection)
            RW_A_NUM(DetectionThreshold,Detection threshold,"The ambushers count as having detected the enemy once they know about one this well. The scale is 0 to 4; higher needs a clearer sighting.",1.5)
            RW_A_BOOL(DetectAI,Detect AI,"Off detects only players of the trigger side. On also detects their AI units. On costs more performance.",false)

            RW_INTEL_DROPS

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "An ambush on a river. Place the module in the water. At mission start the channel is measured and a crouched line is planned on one bank, facing the water. When a boat or a wading player of the trigger side comes near, the line appears and holds fire until they are abreast of it or someone fires near it. It signals with a whistle by day or an illumination flare at night. A B40 gunner fires at the lead boat and the rest open fire. A boat is never stopped by script, so it can still escape. If the players leave first the line despawns and waits again. Reports in the export whether it sprang, how, and its losses, kills and contacts. Sites can also be created from rw_import.txt with waterwayAmbush instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_BoobyTrapArea
    class RW_Core_BoobyTrapArea: Module_F {
        scope = 2;
        displayName = "Booby Trap Area";
        category = "RW_Systems";
        function = "RW_fnc_moduleBoobyTrapArea";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(BoobyTrapId,ID,"Names this area in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_SIDE(TriggerSide,Trigger side,"Players of this side arm the area by coming close. Every other side knows where the traps are so their AI walk round them. Any unit that steps on one still sets it off.","""west""")
            RW_A_NUM(Radius,Radius,"Meters around the module. Traps are scattered inside this circle. Minimum 10.",100)
            RW_A_NUM(CountMin,Minimum traps,"Fewest traps placed when the area arms.",3)
            RW_A_NUM(CountMax,Maximum traps,"Most traps placed when the area arms.",6)
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters. The traps are placed when a player of the trigger side comes this close. Raised to the area radius when set lower.",200)
            RW_A_BOOL(Debug,Debug,"Log the area to the server RPT and draw the area and its traps as debug map markers. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingTraps,Traps)
            RW_A_BOOL(PunjiSmall,Small punji,"Small punji pit.",true)
            RW_A_BOOL(PunjiLarge,Large punji,"Large punji pit.",true)
            RW_A_BOOL(ToePopper,Toe-popper,"Toe-popper.",true)
            RW_A_BOOL(TripwireFrag,Tripwire frag,"Frag grenade on a tripwire.",true)
            RW_A_BOOL(TripFlare,Trip flare,"Trip flare.",true)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "An area where booby traps can be placed. When a player of the trigger side comes within the trigger radius, a number of traps between the minimum and maximum is scattered inside the circle. A spot in water, on a steep slope, within 5 m of a building or within 2 m of another trap is skipped. Every side but the trigger side is told where the traps are, so enemy and civilian AI walk round them; any unit that steps on one still sets it off. A detonated or disarmed trap stays gone. Reports in the export how many were placed, detonated and disarmed. Areas can also be created from rw_import.txt with boobyTrapArea instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_Tracker
    class RW_Core_Tracker: Module_F {
        scope = 2;
        displayName = "Tracker";
        category = "RW_Systems";
        function = "RW_fnc_moduleTracker";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(TrackerId,ID,"Names this tracker zone in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_SIDE(TargetSide,Tracker side,"Side of the spawned trackers.","""east""")
            RW_A_BOOL(Debug,Debug,"Log spawns and the hunt to the server RPT and draw its debug map markers. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingUnits,Units)
            RW_A_STR(UnitClassnames,Unit classnames,"Infantry classnames. The first one always leads the group; the rest are picked at random. Separate with commas or new lines.","""O_hssn_pavn65_scout_type56 O_hssn_pavn65_scout_type56 O_hssn_pavn65_scout_type56""")
            RW_A_NUM(MinGroupSize,Minimum group size,"",2)
            RW_A_NUM(MaxGroupSize,Maximum group size,"",4)
            class SpeedMode: Combo {
                property = RW_PROP(SpeedMode);
                displayName = "Speed";
                tooltip = "How fast the trackers follow the trail.";
                typeName = "STRING";
                defaultValue = """LIMITED""";
                class Values {
                    class Limited { name = "Limited"; value = "LIMITED"; };
                    class Normal { name = "Normal"; value = "NORMAL"; };
                    class Full { name = "Full"; value = "FULL"; };
                };
            };

            RW_HEADING(HeadingSpawn,Spawning)
            RW_A_SIDE(TriggerSide,Trigger side,"Trackers spawn when this side enters the zone and hunt the nearest group of it on foot. This side is also the enemy whose detections and kills are counted.","""west""")
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters.",1000)
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Keeps aircraft from triggering the spawn or being detected by the dog.",45)
            RW_A_BOOL(Repeat,Repeat,"Keep spawning new trackers. Each waits until fewer than the maximum are alive and then the repeat interval and then the trigger is armed again.",false)
            RW_A_NUM(RepeatInterval,Repeat interval,"Seconds.",600)
            RW_A_NUM(MaxActive,Maximum alive,"Tracker groups from this zone alive at the same time.",1)

            RW_HEADING(HeadingTrail,Trail)
            RW_A_NUM(AlwaysTrackChance,Always track chance,"Percent chance that the hunted group leaves footprints at any speed. Otherwise only moving faster than a walk leaves footprints.",20)
            RW_A_NUM(FootprintLifetime,Footprint lifetime,"Minutes before a footprint is too old to follow.",20)
            RW_A_STR(NoFootprintGrids,No-footprint grids,"8-digit grids written without spaces where nobody leaves footprints for any tracker. Separate with commas or spaces or new lines.","""""")
            RW_A_NUM(NoFootprintRadius,No-footprint radius,"Meters around each no-footprint grid.",500)

            RW_HEADING(HeadingPursuit,Pursuit)
            RW_A_NUM(PredictMin,Minimum push distance,"Meters the trackers walk on along the last heading of a lost trail.",200)
            RW_A_NUM(PredictMax,Maximum push distance,"Meters.",300)
            RW_A_NUM(SearchTime,Search time,"Seconds the trackers search the area after the push.",90)
            RW_A_NUM(GiveUpTime,Give up time,"Seconds after a failed search without a fresh trail before the trackers give up.",300)
            RW_A_NUM(DespawnDistance,Despawn distance,"Trackers that gave up are deleted once no player of the trigger side is this many meters from them.",800)

            RW_HEADING(HeadingTargets,Targets)
            RW_A_NUM(IgnoreHeight,Ignore height,"Meters. Trackers ignore enemies in vehicles above this height and in any aircraft so they keep to the trail.",60)
            RW_A_STR(IgnoreClassnames,Ignored classnames,"Unit or vehicle classnames the trackers ignore. Separate with commas or new lines.","""""")

            RW_HEADING(HeadingDog,Dog)
            RW_A_NUM(DogChance,Dog chance,"Percent chance that a tracker group has a dog.",50)
            RW_A_STR(DogClassnames,Dog classnames,"Dog classnames. One is picked at random. Separate with commas or new lines.","""Alsatian_Random_F Alsatian_Black_F Alsatian_Sandblack_F Fin_random_F Fin_blackwhite_F Fin_ocherwhite_F""")
            RW_A_NUM(DogDetectDay,Day detection range,"Meters at which the dog smells an enemy by day.",15)
            RW_A_NUM(DogDetectNight,Night detection range,"Meters.",10)
            RW_A_NUM(DogLead,Lead distance,"Meters the dog ranges ahead of its handler.",12)
            RW_A_NUM(DogHarassRange,Harassment range,"Meters within which the dog runs at the enemy.",5)

            RW_HEADING(HeadingSignals,Signal shots)
            RW_A_BOOL(SignalShots,Signal shots,"A tracker fires into the air every few footprints and when the trail is found again.",true)
            RW_A_NUM(SignalShotInterval,Signal shot interval,"Footprints reached between signal shots.",5)

            RW_HEADING(HeadingDetection,Detection)
            RW_A_NUM(DetectionThreshold,Detection threshold,"The trackers count as having detected the enemy once they know about one this well. The scale is 0 to 4; higher needs a clearer sighting.",1.5)
            RW_A_BOOL(DetectAI,Detect AI,"Off detects only players of the trigger side. On also detects their AI units. On costs more performance.",false)

            RW_INTEL_DROPS

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "A tracker zone centred on this module. When the trigger side enters it a small group of trackers spawns and follows the footprints of the nearest group on foot. Groups moving faster than a walk leave footprints. When the trail runs out the trackers push on and search and give up if they find nothing. A dog may come with them. Reports in the export how many groups spawned and gave up and the detections and losses and kills. Tracker zones can also be created from rw_import.txt with tracker instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_Reinforcements
    class RW_Core_Reinforcements: Module_F {
        scope = 2;
        displayName = "Reinforcements";
        category = "RW_Systems";
        function = "RW_fnc_moduleReinforcements";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(ReinforcementsId,ID,"Names this reinforcements zone in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_SIDE(TargetSide,Reinforcement side,"Side of the spawned reinforcements.","""east""")
            RW_A_BOOL(Debug,Debug,"Log the detection and the hunt to the server RPT and draw its debug map markers. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingUnits,Units)
            RW_A_STR(UnitClassnames,Unit classnames,"Infantry classnames. The first one always leads the group; the rest are picked at random. Separate with commas or new lines.","""O_hssn_pavn65_squadleader_type56 O_hssn_pavn65_antitank_rpg2_sks O_hssn_pavn65_asstgunner_b40_type56 O_hssn_pavn65_squadleader_k50m O_hssn_pavn65_machinegunner_dp27 O_hssn_pavn65_asstgunner_dp27_sks O_hssn_pavn65_squadleader_sks O_hssn_pavn65_grenadier_sks O_hssn_pavn65_rifleman_sks O_hssn_pavn65_squadleader_type56 O_hssn_pavn65_ammobearer O_hssn_pavn65_rifleman_type56""")

            RW_HEADING(HeadingDetection,Detection)
            RW_A_SIDE(TriggerSide,Trigger side,"A unit of the reinforcement side inside the radius that knows about this side calls the reinforcements. This side is also the enemy whose detections and kills are counted.","""west""")
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters around the module. Only a reinforcement-side unit inside it can call a party.",500)
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Units above this are ignored both as callers and as the group being hunted.",20)
            RW_A_NUM(Chance,Chance,"Percent chance from 0 to 100 that a detection sends reinforcements. Either result disarms the zone.",100)
            RW_A_NUM(DetectionThreshold,Detection threshold,"A unit counts as having spotted the trigger side once it knows about one this well. The scale is 0 to 4; higher needs a clearer sighting.",1.5)

            RW_HEADING(HeadingSpawn,Spawning)
            RW_A_NUM(SpawnDistance,Spawn distance,"Meters behind the unit that made the detection.",300)
            RW_A_NUM(SafetyDistance,Safety distance,"Meters. The main group spawns at least this far from the trigger side.",200)
            RW_A_NUM(DelayMin,Minimum delay,"Seconds before the first wave appears. The wait is random between this and the maximum.",10)
            RW_A_NUM(DelayMax,Maximum delay,"Seconds.",30)
            RW_A_NUM(WaveMin,Minimum first group,"Men in the first group.",2)
            RW_A_NUM(WaveMax,Maximum first group,"",4)
            RW_A_NUM(PursuitMin,Minimum later wave,"Men in each later wave.",4)
            RW_A_NUM(PursuitMax,Maximum later wave,"",6)
            RW_A_NUM(ExtraWaves,Extra waves,"How many more waves can follow the first. Each starts when the previous one spots the trigger side. 0 to 4.",3)
            RW_A_NUM(MaxGroups,Maximum groups,"Reinforcement groups from this zone alive at the same time. Includes the flank pairs.",20)
            RW_A_BOOL(ReleaseForceWalk,Release force walk,"Groups without a dog are released from the AI Tweaks force walk after they spawn. A group with a dog stays at a walk.",false)

            RW_HEADING(HeadingFlanks,Flanks)
            RW_A_BOOL(SideGroups,Flank pairs,"Two pairs spawn to either side of the hunted group and close in with the first wave.",true)
            RW_A_NUM(SideDistance,Flank distance,"Meters from the hunted group to each flank pair.",200)

            RW_HEADING(HeadingDog,Dog)
            RW_A_NUM(DogChance,Dog chance,"Percent chance that the first group has a dog.",50)
            RW_A_STR(DogClassnames,Dog classnames,"Dog classnames. One is picked at random. Separate with commas or new lines.","""Alsatian_Random_F Alsatian_Black_F Alsatian_Sandblack_F Fin_random_F Fin_blackwhite_F Fin_ocherwhite_F""")
            RW_A_NUM(DogDetectDay,Day detection range,"Meters at which the dog smells an enemy by day.",15)
            RW_A_NUM(DogDetectNight,Night detection range,"Meters.",10)
            RW_A_NUM(DogLead,Lead distance,"Meters the dog ranges ahead of its handler.",12)
            RW_A_NUM(DogHarassRange,Harassment range,"Meters within which the dog runs at the enemy.",5)

            RW_HEADING(HeadingTrail,Trail)
            RW_A_NUM(FootprintLifetime,Footprint lifetime,"Minutes before a footprint is too old to follow.",20)
            RW_A_NUM(GiveUpTime,Give up time,"Seconds without a fight and without a fresh footprint before a group is deleted where it stands. 0 keeps them out until they die.",360)

            RW_HEADING(HeadingTargets,Targets)
            RW_A_NUM(IgnoreHeight,Ignore height,"Meters. Reinforcements ignore enemies in vehicles above this height and in any aircraft so they keep to the trail.",60)
            RW_A_STR(IgnoreClassnames,Ignored classnames,"Unit or vehicle classnames the reinforcements ignore. Separate with commas or new lines.","""""")

            RW_HEADING(HeadingLimits,Limits)
            RW_A_NUM(PartyCap,Party cap,"Reinforcement parties alive at once across every reinforcements zone. A zone at the cap stays armed.",6)
            RW_A_NUM(GroupCooldown,Group cooldown,"Seconds before another zone can send a party after the same group.",120)

            RW_HEADING(HeadingSounds,Sounds)
            RW_A_NUM(SoundInterval,Sound interval,"Seconds between ambient sounds from the first wave and the flank pairs. 0 for none.",30)
            RW_A_BOOL(Whistling,Whistling,"Those groups whistle as they close in.",true)
            RW_A_BOOL(Silent,Silence,"An equal chance each interval that the group stays quiet.",false)
            RW_A_BOOL(Radio,Radio,"Every wave plays radio chatter while within 100 meters of a player.",false)

            RW_INTEL_DROPS

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "A reinforcements zone centred on this module. When a unit of the reinforcement side inside the radius knows about the trigger side a hunting party spawns behind them: a main group that may have a dog and two flank pairs. They follow the footprints of that group and later waves spawn when the hunters spot the trigger side. A group that loses the trail is deleted where it stands. The zone triggers once. Reports in the export whether it triggered and the wave reached and the detections and losses and kills. Reinforcements can also be created from rw_import.txt with reinforcements instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_MountedQRF
    class RW_Core_MountedQRF: Module_F {
        scope = 2;
        displayName = "Mounted QRF";
        category = "RW_Systems";
        function = "RW_fnc_moduleMountedQRF";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(MountedQrfId,ID,"Names this mounted QRF zone in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_SIDE(TargetSide,Vehicle side,"Side of the spawned column. A unit of this side inside the radius calls the column when it knows about the trigger side.","""east""")
            RW_A_BOOL(Debug,Debug,"Log the detection and the column to the server RPT and draw its debug map markers. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingVehicles,Vehicles)
            RW_A_STR(VehicleClassnames,Vehicle classnames,"Land vehicle classnames. Each spawned vehicle is picked at random. Separate with spaces or new lines.","""vn_o_wheeled_z157_mg_02 vn_o_wheeled_z157_mg_01 vn_o_wheeled_btr40_mg_04""")
            RW_A_NUM(MinVehicles,Minimum vehicles,"Minimum number of vehicles in the column.",1)
            RW_A_NUM(MaxVehicles,Maximum vehicles,"Maximum number of vehicles in the column.",2)
            RW_A_STR(CrewClassname,Crew classnames,"Infantry classnames. Each driver and gunner and commander gets one at random. Empty uses the first passenger class or the vehicle default crew when there are no passengers. Separate with commas or new lines.","""O_hssn_pavn65_squadleader_type56 O_hssn_pavn65_antitank_rpg2_sks O_hssn_pavn65_asstgunner_b40_type56 O_hssn_pavn65_squadleader_k50m O_hssn_pavn65_machinegunner_dp27 O_hssn_pavn65_asstgunner_dp27_sks O_hssn_pavn65_squadleader_sks O_hssn_pavn65_grenadier_sks O_hssn_pavn65_rifleman_sks O_hssn_pavn65_squadleader_type56 O_hssn_pavn65_ammobearer O_hssn_pavn65_rifleman_type56""")
            RW_A_BOOL(FillCargo,Fill cargo seats,"Fill every passenger seat from the passenger classnames. Full troop trucks add a lot of AI.",true)
            RW_A_STR(PassengerClassnames,Passenger classnames,"Infantry classes picked at random to fill every passenger seat. They share one group and get out together. Separate with spaces or new lines.","""""")

            RW_HEADING(HeadingDetection,Detection)
            RW_A_SIDE(TriggerSide,Trigger side,"A unit of the vehicle side inside the radius that knows about this side calls the column. This side is also the enemy whose detections and kills are counted.","""west""")
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters around the module. Only a vehicle-side unit inside it can call the column.",500)
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Units above this are ignored both as callers and as the group being hunted.",20)
            RW_A_NUM(Chance,Chance,"Percent chance from 0 to 100 that a detection sends a column. Either result disarms the zone.",100)
            RW_A_NUM(DetectionThreshold,Detection threshold,"A unit counts as having spotted the trigger side once it knows about one this well. The scale is 0 to 4; higher needs a clearer sighting.",1.5)

            RW_HEADING(HeadingSpawn,Spawning)
            RW_A_NUM(SpawnDistance,Spawn distance,"Meters from the spotted group to the road the column starts on.",1000)
            RW_A_NUM(SafetyDistance,Safety distance,"Meters. The column spawns at least this far from the trigger side.",300)
            RW_A_NUM(DismountDistance,Dismount distance,"Meters from the spotted group at which passengers get out. Drivers and gunners stay mounted.",200)
            RW_A_STR(RouteTypes,Road types,"Road types the column may start on: mainroad road track trail hidden. Hidden roads are not drawn on the map. Separate with spaces or new lines.","""mainroad road track hidden""")
            RW_A_NUM(SnapRadius,Search radius,"Meters from each candidate point to look for a road.",200)

            RW_HEADING(HeadingLimits,Limits)
            RW_A_NUM(ResponseCap,Response cap,"Columns alive at once across every mounted QRF zone. A zone at the cap stays armed.",3)
            RW_A_NUM(GroupCooldown,Group cooldown,"Seconds before another zone can send a column after the same group. A zone in that wait stays armed.",120)

            RW_INTEL_DROPS

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "A mounted QRF zone centred on this module. When a unit of the vehicle side inside the radius knows about the trigger side a column spawns on a road and drives toward the spotted group. Passengers get out near that group and assault on foot while the crews stay in the vehicles. The zone triggers once. A failed chance roll disarms it too. Reports whether it triggered and the vehicles sent and lost and the detections and losses and kills. Mounted QRF zones can also be created from rw_import.txt with mountedQrf instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_Convoy
    class RW_Core_Convoy: Module_F {
        scope = 2;
        displayName = "Convoy";
        category = "RW_Objectives";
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
            RW_A_BOOL(Debug,Debug,"Log the route and spawns to the server RPT and draw the route as a debug map marker. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingVehicles,Vehicles)
            RW_A_STR(VehicleClassnames,Vehicle classnames,"Land vehicle classnames in convoy order. The first one leads. Separate with commas or new lines.","""vn_o_wheeled_z157_02 vn_o_wheeled_z157_01 vn_o_wheeled_z157_repair vn_o_wheeled_z157_fuel""")
            RW_A_NUM(VehicleSpacing,Vehicle spacing,"Meters between vehicles.",40)

            RW_HEADING(HeadingCrew,Crew and cargo)
            RW_A_STR(CrewClassname,Crew classnames,"Infantry classnames. Each driver and gunner and commander gets one at random. Empty uses the default crew of each vehicle. Separate with commas or new lines.","""O_hssn_pavn65_sentry_sks O_hssn_pavn65_sentry_sks""")
            RW_A_STR(PassengerClassnames,Passenger classnames,"Infantry classes picked at random to fill every passenger seat. Each vehicle's passengers are their own group. Empty spawns no passengers. Full troop trucks add a lot of AI. Separate with commas or new lines.","""O_hssn_pavn65_squadleader_type56 O_hssn_pavn65_antitank_rpg2_sks O_hssn_pavn65_asstgunner_b40_type56 O_hssn_pavn65_squadleader_k50m O_hssn_pavn65_machinegunner_dp27 O_hssn_pavn65_asstgunner_dp27_sks O_hssn_pavn65_squadleader_sks O_hssn_pavn65_grenadier_sks O_hssn_pavn65_rifleman_sks O_hssn_pavn65_squadleader_type56 O_hssn_pavn65_ammobearer O_hssn_pavn65_rifleman_type56""")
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
            RW_A_BOOL(Cached,Cached,"On keeps the convoy driving its route as data while no player is near. It sets off at mission start and comes onto the map when the trigger side is within the trigger radius of its lead or tail. Spawn mode is not used.",true)
            RW_A_NUM(CachedSpeed,Cached speed,"km/h the convoy drives while it is off the map.",25)
            class SpawnMode: Combo {
                property = RW_PROP(SpawnMode);
                displayName = "Spawn mode";
                tooltip = "Trigger spawns when the trigger side comes near the module. Timer spawns after the spawn delay. Not used when Cached is on.";
                typeName = "STRING";
                defaultValue = """trigger""";
                class Values {
                    class Trigger { name = "Trigger"; value = "trigger"; };
                    class Timer { name = "Timer"; value = "timer"; };
                };
            };
            class ActiveTime: Combo {
                property = RW_PROP(ActiveTime);
                displayName = "Active time";
                tooltip = "Day and night spawns in either light. Day waits until it is light. Night waits until it is dark. A convoy already driving finishes its route.";
                typeName = "STRING";
                defaultValue = """both""";
                class Values {
                    class Both { name = "Day and night"; value = "both"; };
                    class Day { name = "Day"; value = "day"; };
                    class Night { name = "Night"; value = "night"; };
                };
            };
            RW_A_SIDE(TriggerSide,Trigger side,"The convoy spawns when this side enters the trigger. The convoy is not deleted at its end while players of this side are near.","""west""")
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters. With Cached on it is measured from the convoy and the convoy leaves the map again 200 m further out.",1000)
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Players higher than this do not count as on the ground. Aircraft use the air trigger radius instead.",20)
            RW_A_AIR("Meters. A player of the trigger side in a flying helicopter or plane this close spawns it at any height and keeps it on the map until 200 meters further out. 0 leaves aircraft out.")
            RW_A_NUM(SpawnDelay,Spawn delay,"Seconds after mission start before a timer or cached convoy sets off.",0)
            RW_A_BOOL(Repeat,Repeat,"Keep spawning new convoys. Each waits until fewer than the maximum are alive and then the repeat interval. In trigger mode the trigger is armed again.",false)
            RW_A_NUM(RepeatInterval,Repeat interval,"Seconds.",900)
            RW_A_NUM(MaxActive,Maximum alive,"Convoys from this module alive at the same time.",1)

            RW_HEADING(HeadingEnd,End)
            RW_A_NUM(DeleteSafeDistance,Delete distance,"Meters. A convoy at its end is deleted only once no player of the trigger side is this close.",500)

            RW_HEADING(HeadingDetection,Detection)
            RW_A_NUM(DetectionThreshold,Detection threshold,"The convoy counts as having detected the enemy once it knows about one this well. The scale is 0 to 4; higher needs a clearer sighting. The enemy is the trigger side.",1.5)
            RW_A_BOOL(DetectAI,Detect AI,"Off detects only players of the trigger side. On also detects their AI units. On costs more performance.",false)

            RW_INTEL_DROPS_DEF(75,"""O_hssn_pavn65_sentry_sks O_hssn_pavn65_sentry_sks""")

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Spawns a convoy that drives a planned road route from its start through an optional point of interest to its end, where it is deleted. Day or night holds the next spawn until the light matches, and a convoy already on the road finishes its route. Reports arrivals, losses, enemy kills and the grids of its latest contacts in the export. Convoys can also be created from rw_import.txt with convoy instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_BoatRoute
    class RW_Core_BoatRoute: Module_F {
        scope = 2;
        displayName = "Boat Route";
        category = "RW_Objectives";
        function = "RW_fnc_moduleBoatRoute";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(BoatRouteId,ID,"Names this boat route in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_SIDE(TargetSide,Boat side,"Side of the spawned boats.","""east""")
            RW_A_BOOL(Debug,Debug,"Log the route and spawns to the server RPT and draw the route as a debug map marker. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingBoats,Boats)
            RW_A_STR(BoatClassnames,Boat classnames,"Boat classnames picked at random for each boat. Separate with commas or new lines.","""vn_o_boat_01_00 vn_o_boat_01_04 vn_o_boat_01_mg_03 vn_o_boat_01_mg_04 vn_o_boat_01_mg_01 vn_o_boat_01_mg_02 vn_o_boat_01_01 vn_o_boat_02_mg_03 vn_o_boat_02_03 vn_o_boat_02_01 vn_o_boat_07_02 vn_o_boat_07_01""")
            RW_A_NUM(BoatCount,Boats,"Boats in each column.",1)
            RW_A_NUM(BoatSpacing,Boat spacing,"Meters between boats in a column.",40)
            RW_A_NUM(BoatSpeed,Boat speed,"km/h. Boats go 1.4 times this speed once shot at.",25)

            RW_HEADING(HeadingCrew,Crew and cargo)
            RW_A_STR(CrewClassname,Crew classnames,"Infantry classnames. Each driver and gunner gets one at random. Empty uses the default crew of each boat. Separate with commas or new lines.","""O_hssn_nlf68_scout_mat49_localforce O_hssn_nlf68_scout_mat49_localforce O_hssn_nlf68_squadleader_ak_localforce O_hssn_nlf68_squadleader_mat49_localforce O_hssn_nlf68_rifleman_m1garand_localforce O_hssn_nlf68_rifleman_m1carbine_localforce O_hssn_nlf68_squadleader_mat49_localforce O_hssn_nlf68_rifleman_m1carbine_localforce O_hssn_nlf68_rifleman_k98k_localforce""")
            RW_A_STR(PassengerClassnames,Passenger classnames,"Infantry classes picked at random to fill every passenger seat. Passengers stay aboard. Empty spawns no passengers. Separate with commas or new lines.","""O_hssn_nlf68_scout_mat49_localforce O_hssn_nlf68_scout_mat49_localforce O_hssn_nlf68_squadleader_ak_localforce O_hssn_nlf68_squadleader_mat49_localforce O_hssn_nlf68_rifleman_m1garand_localforce O_hssn_nlf68_rifleman_m1carbine_localforce O_hssn_nlf68_squadleader_mat49_localforce O_hssn_nlf68_rifleman_m1carbine_localforce O_hssn_nlf68_rifleman_k98k_localforce""")
            RW_A_STR(CargoItems,Cargo items,"Item or weapon or magazine or backpack classnames. Each is placed once in a random boat of the column. When any are listed the default inventory of every boat is removed. Separate with commas or new lines.","""""")

            RW_HEADING(HeadingRoute,Route)
            RW_A_STR(StartGrid,Start,"Empty starts on the water nearest this module. edge starts on the map edge water nearest the first waypoint. Or a marker name or an 8-digit grid.","""""")
            RW_A_STR(WaypointGrids,Waypoints,"Marker names or 8-digit grids in travel order. Boats steer straight from point to point so the waypoints must follow the water. Points not on water are moved to the nearest water. Separate with commas or new lines.","""""")
            RW_A_STR(HaltWaypoints,Pause waypoints,"Numbers of the waypoints where the column pauses. 1 is the first waypoint. Separate with commas or spaces.","""""")
            RW_A_NUM(HaltTime,Pause time,"Seconds the column pauses at each pause waypoint.",60)
            RW_A_STR(EndGrid,End,"Empty ends at the last waypoint. edge ends on the map edge water nearest the last waypoint. Or a marker name or an 8-digit grid. The boats are deleted at the end.","""""")
            RW_A_NUM(ArrivalRadius,Waypoint radius,"Meters. Keep it smaller than the gap between waypoints.",10)
            RW_A_NUM(WaterSnapRadius,Water search radius,"Meters to look for water around a point that is on land.",25)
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
            RW_A_BOOL(Cached,Cached,"On keeps the column moving along its route as data at the boat speed while no player is near. It sets off at mission start and comes onto the map when the trigger side is within the trigger radius of its lead or tail. Spawn mode is not used.",true)
            class SpawnMode: Combo {
                property = RW_PROP(SpawnMode);
                displayName = "Spawn mode";
                tooltip = "Trigger spawns when the trigger side comes near the module. Timer spawns after the spawn delay. Not used when Cached is on.";
                typeName = "STRING";
                defaultValue = """trigger""";
                class Values {
                    class Trigger { name = "Trigger"; value = "trigger"; };
                    class Timer { name = "Timer"; value = "timer"; };
                };
            };
            class ActiveTime: Combo {
                property = RW_PROP(ActiveTime);
                displayName = "Active time";
                tooltip = "Day and night spawns in either light. Day waits until it is light. Night waits until it is dark. A column already on the water finishes its route.";
                typeName = "STRING";
                defaultValue = """both""";
                class Values {
                    class Both { name = "Day and night"; value = "both"; };
                    class Day { name = "Day"; value = "day"; };
                    class Night { name = "Night"; value = "night"; };
                };
            };
            RW_A_SIDE(TriggerSide,Trigger side,"The boats spawn when this side enters the trigger. The boats are not deleted at their end while players of this side are near.","""west""")
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters. With Cached on it is measured from the column and the column leaves the map again 200 m further out.",1000)
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Players higher than this do not count as on the ground. Aircraft use the air trigger radius instead.",20)
            RW_A_AIR("Meters. A player of the trigger side in a flying helicopter or plane this close spawns it at any height and keeps it on the map until 200 meters further out. 0 leaves aircraft out.")
            RW_A_NUM(SpawnDelay,Spawn delay,"Seconds after mission start before a timer or cached column sets off.",0)
            RW_A_BOOL(Repeat,Repeat,"Keep spawning new columns. Each waits until fewer than the maximum are alive and then the repeat interval. In trigger mode the trigger is armed again.",false)
            RW_A_NUM(RepeatInterval,Repeat interval,"Seconds.",900)
            RW_A_NUM(MaxActive,Maximum alive,"Columns from this module alive at the same time.",1)

            RW_HEADING(HeadingEnd,End)
            RW_A_NUM(DeleteSafeDistance,Delete distance,"Meters. A column at its end or stuck is deleted only once no player of the trigger side is this close.",500)
            RW_A_NUM(StuckTime,Stuck time,"Seconds without the lead getting closer to its next waypoint before the column counts as stuck.",60)

            RW_HEADING(HeadingDetection,Detection)
            RW_A_NUM(DetectionThreshold,Detection threshold,"The boats count as having detected the enemy once they know about one this well. The scale is 0 to 4; higher needs a clearer sighting. The enemy is the trigger side.",1.5)
            RW_A_BOOL(DetectAI,Detect AI,"Off detects only players of the trigger side. On also detects their AI units. On costs more performance.",false)

            RW_INTEL_DROPS_DEF(10,"""O_hssn_nlf68_scout_mat49_localforce O_hssn_nlf68_scout_mat49_localforce O_hssn_nlf68_squadleader_ak_localforce O_hssn_nlf68_squadleader_mat49_localforce O_hssn_nlf68_rifleman_m1garand_localforce O_hssn_nlf68_rifleman_m1carbine_localforce O_hssn_nlf68_squadleader_mat49_localforce O_hssn_nlf68_rifleman_m1carbine_localforce O_hssn_nlf68_rifleman_k98k_localforce""")

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Spawns a column of boats that follows an exact route of waypoints along the water from its start through optional pauses to its end, where it is deleted. Boats steer straight between waypoints, so the waypoints must follow the river. Gunners return fire and the column speeds on along its route once shot at. Reports arrivals, losses, stuck columns, enemy kills and the grids of its latest contacts in the export. Boat routes can also be created from rw_import.txt with boatRoute instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_LogisticsRoute
    class RW_Core_LogisticsRoute: Module_F {
        scope = 2;
        displayName = "Logistics Route";
        category = "RW_Systems";
        function = "RW_fnc_moduleLogisticsRoute";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(LogisticsRouteId,ID,"Names this route in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_SIDE(TargetSide,Route side,"Side of every boat crew and truck crew and mule on the route.","""east""")
            RW_A_SIDE(TriggerSide,Trigger side,"Players of this side make a stage spawn when they come near. Mules reveal when this side comes close.","""west""")
            RW_A_BOOL(Debug,Debug,"Log the route and each load to the server RPT and draw the stages and loads as debug map markers. Admins show the markers with the rwdebug chat command or the ACE menu.",false)
            class Stages: Edit {
                property = RW_PROP(Stages);
                control = "EditMulti5";
                displayName = "Stages";
                tooltip = "The ordered stage list in the same format as the stages key of a logisticsRoute instruction. Each stage is a list of [key, value] pairs with a type of boat or truck or carry or stash or drop. The first and last stage are a boat or truck at edge. See examples/rw_import_logisticsroute.txt.";
                typeName = "STRING";
                defaultValue = """""";
            };

            RW_HEADING(HeadingSchedule,Schedule)
            RW_A_NUM(LoadInterval,Load interval,"Seconds between loads leaving the entry. Loads leave only at night. Minimum 60.",1200)
            RW_A_NUM(PresenceRadius,Presence radius,"Meters. A stage spawns its men and vehicles while a player of the trigger side is this close to its load and goes back to data 200 meters further out.",1000)
            RW_A_AIR("Meters. A player of the trigger side in a flying helicopter or plane this close to a load spawns its stage at any height and holds it until 200 meters further out. 0 leaves aircraft out.")
            RW_A_NUM(DeleteSafeDistance,Delete distance,"Meters. A carrier that is done with its load is deleted only once no player of the trigger side is this close.",500)
            RW_A_NUM(StashTime,Stash time,"Seconds a load stays at each stash once its packs have been handed over.",20)
            RW_A_NUM(WaitTime,Drop wait time,"Seconds the truck waits at a drop when the drop stage gives no waitTime.",120)
            RW_A_NUM(DropRadius,Drop radius,"Meters. Each handoff adds a delivery to the Destroy or Camp nearest the drop point within this distance.",100)

            RW_HEADING(HeadingBoats,Boats and trucks)
            RW_A_STR(BoatClassnames,Boat classnames,"Boat classnames picked at random for each load. Separate with commas or new lines.","""vn_o_boat_01_00 vn_o_boat_01_04 vn_o_boat_02_01 vn_o_boat_02_03""")
            RW_A_NUM(BoatSpeed,Boat speed,"km/h. Boats go 1.4 times this speed once shot at.",15)
            RW_A_STR(TruckClassnames,Truck classnames,"Truck classnames picked at random for each load. Separate with commas or new lines.","""vn_o_wheeled_z157_01 vn_o_wheeled_z157_02""")
            RW_A_NUM(TruckSpeed,Truck speed,"km/h. Used only to time a truck stage while no player is near.",25)
            RW_A_STR(CrewClassname,Crew classnames,"Infantry classnames. Each driver and gunner gets one at random. Empty uses the default crew of each vehicle. Separate with commas or new lines.","""O_hssn_nlf68_scout_mat49_localforce O_hssn_nlf68_scout_mat49_localforce""")
            RW_A_STR(EscortClassnames,Escort classnames,"Infantry classes picked at random to fill every passenger seat of the boats and trucks. Empty spawns no escorts. Separate with commas or new lines.","""O_hssn_nlf68_scout_mat49_localforce O_hssn_nlf68_scout_mat49_localforce""")
            RW_A_STR(CargoItems,Cargo items,"Item or weapon or magazine or backpack classnames placed in each truck as its own cargo beside the load. The boats and trucks never keep their default inventory. Boats carry the load only in their men's packs. Separate with commas or new lines.","""""")
            RW_A_NUM(CrewLingerTime,Crew linger time,"Seconds a boat crew stays at the stash after beaching before it walks off.",120)
            RW_A_NUM(CrewLeaveDistance,Crew leave distance,"Meters a boat crew walks off in a random direction. It is deleted once no player of the trigger side is this close.",300)

            RW_HEADING(HeadingMules,Mules)
            RW_A_STR(MuleClassnames,Mule classnames,"Civilian-looking classes for the mules and stash men. They are spawned on the route side and look unarmed. Separate with commas or new lines.","""vn_c_men_22 vn_c_men_24 vn_c_men_26 vn_c_men_28 vn_c_men_31 vn_c_men_15 vn_c_men_17 vn_c_men_01 vn_c_men_02 vn_c_men_03 vn_c_men_04""")
            RW_A_NUM(MuleCount,Mules per load,"",3)
            RW_A_NUM(MuleSpeed,Mule speed,"km/h. Used only to time a carry stage while no player is near.",4)
            RW_A_STR(PackClassnames,Pack classnames,"Backpack classes the mules carry. Separate with commas or new lines.","""vn_o_pack_01 vn_o_pack_02""")
            RW_A_STR(PackItems,Pack items,"Magazine or item classes for the load. A load is one pack per mule and each pack is filled with one of these picked at random. The packs are handed from carrier to carrier along the route and go loose into a truck's inventory. Empty leaves the packs empty. Separate with commas or new lines.","""vn_rpg2_mag vn_rpd_100_mag vn_rgd33_grenade_mag vn_type56_mag""")
            RW_A_STR(GuardClassname,Stash man classnames,"Infantry classnames. Each stash man is one at random. Empty uses a mule class. Separate with commas or new lines.","""O_hssn_nlf68_scout_mat49_localforce O_hssn_nlf68_scout_mat49_localforce""")
            RW_A_NUM(RevealDistance,Reveal distance,"Meters. The mules reveal when a man of the trigger side comes this close.",15)
            RW_A_NUM(PistolChance,Pistol chance,"Percent chance from 0 to 100 that a revealed mule draws a pistol. The others drop their packs and run.",30)
            RW_A_STR(PistolClassname,Pistol,"Pistol a revealed mule draws.","""vn_m1911""")
            RW_A_STR(PistolMagazine,Pistol magazine,"","""vn_m1911_mag""")

            RW_HEADING(HeadingQuestioning,Questioning)
            RW_A_NUM(RefuseChance,Refuse chance,"Percent chance from 0 to 100 that a handcuffed mule or crewman refuses to talk.",40)
            RW_A_NUM(RefuseChanceEscort,Escort refuse chance,"Percent chance from 0 to 100 that a handcuffed escort refuses to talk.",70)
            RW_A_NUM(DirectionChance,Direction chance,"Percent chance from 0 to 100 that a man who talks also points the way the load was heading.",50)

            RW_HEADING(HeadingRoute,Route planning)
            RW_A_NUM(WaterSnapRadius,Water search radius,"Meters to look for water around a boat waypoint or a stash next to a boat.",50)
            RW_A_NUM(SnapRadius,Road search radius,"Meters to look for a road or trail around a truck or carry point.",200)

            RW_HEADING(HeadingDetection,Detection)
            RW_A_NUM(DetectionThreshold,Detection threshold,"The route units count as having detected the enemy once they know about one this well. The scale is 0 to 4; higher needs a clearer sighting. The enemy is the trigger side.",1.5)
            RW_A_BOOL(DetectAI,Detect AI,"Off detects only players of the trigger side. On also detects their AI units. On costs more performance.",false)

            RW_INTEL_DROPS

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Runs a supply route all night. Loads enter at a map edge and change hands through ordered stages of boats and trucks and disguised mules and stashes to a drop point and leave at another map edge. Units exist only while players are near. Each handoff at a drop adds a delivery to the nearest Destroy or Camp. Reports loads sent and delivered and lost and the stage of each loss plus kills and captures and questioning in the export. Logistics routes can also be created from rw_import.txt with logisticsRoute instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_IntelTurnIn
    class RW_Core_IntelTurnIn: Module_F {
        scope = 2;
        displayName = "Intel Turn-In";
        category = "RW_Systems";
        function = "RW_fnc_moduleIntelTurnIn";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(IntelTurnInId,ID,"Names this turn-in point in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_BOOL(Debug,Debug,"Log the setup and each turn-in and recon photo to the server RPT and draw its debug map markers. Admins show the markers with the rwdebug chat command or the ACE menu.",false)
            RW_A_STR(ObjectClass,Object classname,"Object spawned at the module facing the module direction when no objects are synced to it. Players turn in intel at this object.","""Land_CampingTable_F""")
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "A place to turn in intel. Sync objects such as a table or an officer to this module; with none synced it spawns the object classname here. Players use the ACE interaction Turn in intel on it to hand over every intel item and magazine they carry. Intel is any class listed in the Intel items of a module that spawns enemy AI. Reports in the export each turn-in with the player and group and the items. While any turn-in point exists, photos taken with the SOG Prairie Fire camera of enemy troops, vehicles, static weapons, bodies and wrecks go on the photographer's film roll; handing the roll in here reports them as recon photos. Turn-in points can also be created from rw_import.txt with intelTurnIn instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_KitCarson
    class RW_Core_KitCarson: Module_F {
        scope = 2;
        displayName = "Kit Carson";
        category = "RW_Systems";
        function = "RW_fnc_moduleKitCarson";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(KitCarsonId,ID,"Names this informant in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_BOOL(Debug,Debug,"Log each purchase to the server RPT and draw his debug map marker. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingInformant,Informant)
            RW_A_STR(Class,Classname,"Infantry classname spawned here when no AI unit is synced. He is disarmed and made a civilian.","""C_man_1""")
            RW_A_STR(Name,Name,"Name of a spawned informant. Empty keeps the class name. A synced unit keeps its own name.","""""")
            RW_A_STR(Face,Face,"Face of a spawned informant. Empty keeps the class face.","""""")
            RW_A_STR(Speaker,Speaker,"Voice of a spawned informant. Empty keeps the class voice.","""""")
            RW_A_STR(ActionText,Interaction text,"Text of the ACE interaction.","""Ask about the area""")
            RW_A_STR(Greeting,Greeting,"What he says the first time a player talks to him.","""You are not from this hamlet. Speak.""")
            RW_A_STR(Demand,Demand,"What he says when the player is not carrying a payment whose classname is not listed in Items. A line can set its own. A classname listed in Items is asked for by the name given there.","""Bring something worth my time.""")
            RW_A_STR(Refusal,Refusal,"What he says when the player is not a class that line allows. A line can set its own.","""He looks at you blankly. You need a translator.""")
            RW_A_STR(Depleted,Depleted,"What he says when every line has already been bought.","""I have nothing more for you.""")

            RW_HEADING(HeadingConversation,Conversation)
            class Items: Edit {
                property = RW_PROP(Items);
                control = "EditMulti5";
                displayName = "Items";
                tooltip = "Items he can ask for by name. Each entry is [classname, name] and name is the noun he uses so ledger becomes Bring me the ledger. A conversation line asks for one by setting item to that classname. Empty uses the Seiko watch bottom and the Seiko watch top.";
                typeName = "STRING";
                defaultValue = """[[""""rtbf_sog_watch_1_bottom"""", """"Seiko Watch bottom""""], [""""rtbf_sog_watch_1_top"""", """"Seiko Watch top""""]]""";
            };
            class Conversation: Edit {
                property = RW_PROP(Conversation);
                control = "EditMulti5";
                displayName = "Conversation";
                tooltip = "One entry per thing he can tell. Each entry is a list of settings: id text reply and optionally requires item consume classes demand refusal and tip. item is a classname from Items when he should ask for it by the name listed there. tip has about (an objective id) and grid (8 digits). A line is bought once per mission by anyone on the server. Lines named in requires must already have been bought so a payment can unlock a later tip. Empty means he only gives the greeting.";
                typeName = "STRING";
                defaultValue = """""";
            };

            RW_HEADING(HeadingSite,Site)
            class Composition: Edit {
                property = RW_PROP(Composition);
                control = "EditMulti5";
                displayName = "Composition";
                tooltip = "Optional objects spawned around the informant such as a hut or sandbags. Paste BIS_fnc_objectsGrabber output or a list of [classname, [x, y, z], direction] entries. Offsets are meters from him with the composition facing north. Empty spawns nothing.";
                typeName = "STRING";
                defaultValue = """""";
            };
            RW_A_NUM(ClearRadius,Clear radius,"Meters around him where trees bushes rocks and walls are hidden when the composition spawns. Buildings are kept. 0 clears nothing.",0)
            RW_A_BOOL(DisableSimulation,Freeze dressing,"Disable simulation on the composition objects. Frozen objects do not move or fall over.",true)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Informant. Sync one AI unit or leave none synced to spawn the classname here. He is disarmed and switched to civilian and he stays where he is put. The conversation lists what he can tell. Each line is one ACE choice with its own reply and optional payment and class limit and it can require other lines to have been bought first so a payment unlocks a later tip. Items lists each payment classname and the noun he uses when he asks for it. Each line can be bought once per mission session by anyone on the server. A tip records the objective id and grid in the export. The reply is what players read so put the spoken grid in the reply. An optional composition is spawned around him. Informants can also be created from rw_import.txt with kitCarson instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_Wiretap
    class RW_Core_Wiretap: Module_F {
        scope = 2;
        displayName = "Wiretap";
        category = "RW_Objectives";
        function = "RW_fnc_moduleWiretap";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(WiretapId,ID,"Names this objective in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_BOOL(Debug,Debug,"Log the setup and spawn and each tap and retrieval to the server RPT and draw its debug map markers. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingLine,Pole Line)
            RW_A_STR(RoadTypes,Road types,"Road types the line may follow: trail track road mainroad hidden. Hidden roads are drivable but not drawn on the map. Most SOG maps draw almost every road as hidden. Separate with spaces or new lines.","""mainroad road track hidden""")
            RW_A_NUM(SnapRadius,Snap radius,"Meters from the module to search for a road of those types. With none in range the site is skipped.",100)
            RW_A_NUM(PoleCount,Pole count,"Poles in the line. A road that ends or forks first gives as many as fit.",5)
            RW_A_NUM(PoleSpacing,Pole spacing,"Meters between poles along the road.",100)
            RW_A_NUM(PoleOffset,Pole offset,"Meters from the road object to each pole. Poles alternate sides of the road.",8)
            RW_A_STR(PoleClass,Pole classname,"","""Land_PowerLine_02_pole_junction_A_F""")
            RW_A_NUM(PoleHeight,Pole height,"Meters above the ground where the wires leave the pole.",8)
            RW_A_NUM(WireLength,Wire distance,"Meters from the pole base to where each wire meets the ground.",6)
            RW_A_STR(WireGroundClass,Wire ground object,"Object placed where each wire meets the ground. Empty for none.","""Land_DirtPatch_01_4x4_F""")
            RW_A_NUM(ClearRadius,Clear radius,"Meters around each pole where trees and bushes and walls and buildings are hidden. 0 clears nothing.",4)

            RW_HEADING(HeadingTap,Tapping)
            RW_A_STR(TapItem,Tap item,"Item or magazine a player needs to place a tap. It is used up. Empty lets anyone tap without an item.","""vn_b_item_wiretap""")
            RW_A_STR(TapGroundClass,Tap ground object,"Object placed at the end of the tap wire while a tap is in place. Empty for none.","""vn_b_item_wiretap_gh""")
            RW_A_STR(RewardItem,Reward item,"Item or magazine given for retrieving the tap. Players hand it in at an Intel Turn-In. Empty gives nothing.","""rw_inv_cassette_1""")
            RW_A_NUM(RetrievalDelay,Retrieval delay,"Seconds after placing before the tap can be retrieved.",300)
            RW_A_NUM(ClimbSpeed,Climb speed,"Meters per second up and down the pole. Taller poles take longer.",0.8)
            RW_A_NUM(WorkDuration,Work time,"Seconds at the top to place or retrieve the tap.",5)
            RW_A_STR(AllowedClasses,Allowed classnames,"Player unit classnames that may tap. Empty allows everyone. Separate with commas or new lines.","""""")

            RW_HEADING(HeadingSpawn,Spawning)
            class SpawnMode: Combo {
                property = RW_PROP(SpawnMode);
                displayName = "Spawn mode";
                tooltip = "Trigger spawns the line when the trigger side comes near the module. Timer spawns it after the spawn delay.";
                typeName = "STRING";
                defaultValue = """trigger""";
                class Values {
                    class Trigger { name = "Trigger"; value = "trigger"; };
                    class Timer { name = "Timer"; value = "timer"; };
                };
            };
            RW_A_SIDE(TriggerSide,Trigger side,"The line spawns when this side enters the trigger. This side is also the enemy that the defenders detect and whose kills they count.","""west""")
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters. Keep it beyond view of the line so players do not see it appear.",800)
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Keeps aircraft from triggering the spawn.",20)
            RW_A_NUM(SpawnDelay,Spawn delay,"Seconds after mission start before a timer line spawns.",0)

            RW_OBJ_DEFENDERS_LISTS("""""","""O_hssn_pavn65_squadleader_type56 O_hssn_pavn65_antitank_rpg2_sks O_hssn_pavn65_asstgunner_b40_type56 O_hssn_pavn65_squadleader_k50m O_hssn_pavn65_machinegunner_dp27 O_hssn_pavn65_asstgunner_dp27_sks O_hssn_pavn65_squadleader_sks O_hssn_pavn65_grenadier_sks O_hssn_pavn65_rifleman_sks O_hssn_pavn65_squadleader_type56 O_hssn_pavn65_ammobearer O_hssn_pavn65_rifleman_type56""",0,0)
            RW_INTEL_DROPS

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Objective. Lays a line of telephone poles along the road or trail nearest this module, optionally guarded by sentries and patrols around the middle pole. Players climb any pole to place a wiretap and come back after the retrieval delay to retrieve it for an intel item to hand in at an Intel Turn-In. Retrieving completes the objective. One tap per line per mission. Reports in the export the pole grids, who tapped and retrieved the line and when, and the defenders' detections, losses and kills. A line retrieved in an earlier cycle spawns without defenders and cannot be tapped again. Objectives can also be created from rw_import.txt with wiretap instructions.";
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
                defaultValue = """scan""";
                class Values {
                    class Check { name = "Check here"; value = "check"; };
                    class Search { name = "Search near"; value = "search"; };
                    class Scan { name = "Map scan"; value = "scan"; };
                };
            };
            RW_A_BOOL(DrawMarkers,Draw on map,"Draw the tested circles on the map. Green passed. Red failed on height or slope. Blue failed on water. Orange failed on a road. Slow for a map scan.",false)

            RW_HEADING(HeadingCriteria,Flatness)
            RW_A_NUM(MaxHeightDiff,Maximum height difference,"Meters between the highest and lowest ground inside the circle. Composition objects each sit on the ground so a gentle rise is fine and the slope test limits steep ground.",1)
            RW_A_NUM(MaxSlope,Maximum slope,"Degrees. 0 skips the slope test.",8)

            RW_HEADING(HeadingSearch,Check and Search)
            RW_A_NUM(Radius,Radius,"Meters. Radius of the flat circle to look for which is half the composition width.",10)
            RW_A_NUM(SearchRadius,Search radius,"Meters from the module to look for a flat spot.",300)
            RW_A_NUM(SearchStep,Search step,"Meters between tested spots.",10)

            RW_HEADING(HeadingScan,Map Scan)
            RW_A_STR(ScanRadii,Scan radii,"Circle radii in meters to test at each spot. A radius is half the composition width so 5 8 12.5 covers compositions 10 to 25 m wide. Each site records every radius that passed. Separate with commas or spaces.","""5 8 12.5""")
            RW_A_NUM(ScanStep,Scan step,"Meters between tested spots. Keep it below the widest composition or small flat patches are skipped. Smaller is much slower.",20)
            RW_A_NUM(SiteSpacing,Site spacing,"Meters. Passing spots closer than this to a site with an equal or larger fit are dropped so open flat ground is not listed every scan step. 0 keeps every passing spot.",50)
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Developer tool. Tests whether ground is flat enough for a composition: the height difference and slope inside a circle, with no water or road in it. Trees and buildings are ignored. Remove it from real missions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_CompositionGrabber
    class RW_Core_CompositionGrabber: Module_F {
        scope = 2;
        displayName = "Composition Grabber";
        category = "RW_Indexing";
        function = "RW_fnc_moduleCompositionGrabber";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_A_NUM(Radius,Grab radius,"Meters around you to grab. Keep compositions farther apart than this so one grab does not catch part of the next.",15)
            RW_A_STR(TargetClassnames,Target classnames,"The object of one of these classes nearest the centre is marked as the objective target. Separate with commas or new lines.","""""")
            RW_A_STR(SkipClassnames,Skip classnames,"Classnames never grabbed. Units and crewed vehicles and modules are always skipped. Separate with commas or new lines.","""""")
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Developer tool. Build each composition in Eden facing north. In the mission walk to one and use ACE self-interaction RW Indexing > Grab composition. Every placed object within the grab radius is copied to the clipboard as composition data for an objective Composition field or the backend library, and written to the RPT. Requires ACE. Single player or a hosted session only. Remove it from real missions.";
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
                defaultValue = """scan""";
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

            RW_HEADING(HeadingBoats,Navigable Water)
            RW_A_NUM(MinChannelWidth,Minimum channel width,"Meters a channel must be wide all along for a boat to pass. Narrower stretches such as field ditches are cut out of the network. Widths are measured in scan steps so set it a little above the widest boat.",10)
            RW_A_NUM(MinChannelDepth,Minimum channel depth,"Meters a channel centerline must be below sea level for a boat to pass. Shallower stretches are cut out of the network. Separate from the minimum water depth which only decides where the banks are.",0.8)
            RW_A_NUM(MinNetworkLength,Minimum network length,"Meters. A connected piece of waterway shorter than this in total and no wider than it is dropped as a stray ditch or pool.",600)
            RW_A_NUM(MinSpurLength,Minimum spur length,"Meters. A dead-end branch shorter than this from its tip to the first junction and no wider than it is cut back to the junction. Removes bank notches and short inlets. 0 keeps every branch.",600)
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Developer tool. Probes how the terrain represents water at the module or scans every sea-level waterway wide and deep enough for boats and copies the centerline network with width and depth to the clipboard for the mission planning app. Remove it from real missions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_BuildingIndex
    class RW_Core_BuildingIndex: Module_F {
        scope = 2;
        displayName = "Building Index";
        category = "RW_Indexing";
        function = "RW_fnc_moduleBuildingIndex";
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
                tooltip = "Probe lists buildings near the module in the RPT log. Map scan copies every building and the villages they form to the clipboard. Single player or a hosted session only.";
                typeName = "STRING";
                defaultValue = """scan""";
                class Values {
                    class Probe { name = "Probe here"; value = "probe"; };
                    class Scan { name = "Map scan"; value = "scan"; };
                };
            };
            RW_A_BOOL(DrawMarkers,Draw on map,"Draw a marker on each village. Slow on large maps.",false)

            RW_HEADING(HeadingScan,Map Scan)
            RW_A_STR(BuildingTypes,Building types,"Terrain object types to scan. house building church chapel fuelstation hospital ruin bunker fortress lighthouse watertower quay viewtower. Separate with spaces or new lines.","""house building church chapel fuelstation hospital ruin""")
            RW_A_NUM(JoinDistance,Village distance,"Meters. Buildings no farther apart than this belong to one village.",60)
            RW_A_NUM(ProbeRadius,Probe radius,"Meters around the module that a probe lists.",80)
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Developer tool. Probes the buildings near the module or scans the map and copies every building with its roofed positions and the village it belongs to. The clipboard text is for the mission planning app. Remove it from real missions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_FieldIndex
    class RW_Core_FieldIndex: Module_F {
        scope = 2;
        displayName = "Field Index";
        category = "RW_Indexing";
        function = "RW_fnc_moduleFieldIndex";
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
                tooltip = "Probe reports the ground surface and its clutter at the module in the RPT log. Map scan copies every field to the clipboard. Single player or a hosted session only.";
                typeName = "STRING";
                defaultValue = """probe""";
                class Values {
                    class Probe { name = "Probe here"; value = "probe"; };
                    class Scan { name = "Map scan"; value = "scan"; };
                };
            };
            RW_A_BOOL(DrawMarkers,Draw on map,"Draw each field as a rectangle. Slow on large maps.",false)
            RW_A_NUM(ProbeRadius,Probe radius,"Meters around the module in which a probe lists distinct surfaces.",40)

            RW_HEADING(HeadingScan,Map Scan)
            RW_A_NUM(ScanStep,Scan step,"Meters between sampled spots. Smaller finds smaller plots and takes longer.",20)
            RW_A_NUM(MinCells,Minimum cells,"A field needs at least this many sampled spots.",4)
            RW_A_NUM(MaxHeightDiff,Maximum height difference,"Meters of height change allowed inside one field. 0 keeps every field.",2)
            RW_A_NUM(MaxWaterDepth,Maximum water depth,"Meters below sea level. A field surface flooded up to this depth still counts as a field. Deeper water is never a field so rivers stay in the water network. On a terrain with no surface names shallow water up to this depth is taken as a paddy.",1)
            RW_A_STR(Surfaces,Surface names,"Surface names that count as fields. Empty detects them from clutter and surface names. Names come from a probe. Separate with spaces or new lines.","""""")
            RW_A_STR(Keywords,Keywords,"Words that mark a farm surface when no surface names are set. rice paddy crop wheat corn maize plantation. Add farm when a probe shows that word on this map. Separate with spaces or new lines.","""rice paddy crop wheat corn maize plantation""")
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Developer tool. Probes the ground at the module or scans the map for farm fields and copies each field as a rectangle. Run a probe first and set the surface names when the keywords do not match the map. Remove it from real missions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_MapIndex
    class RW_Core_MapIndex: Module_F {
        scope = 2;
        displayName = "Map Index";
        category = "RW_Indexing";
        function = "RW_fnc_moduleMapIndex";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_BOOL(DrawMarkers,Draw on map,"Draw what each scan finds on the map. Slow on large maps.",false)

            RW_HEADING(HeadingRoads,Roads)
            RW_A_BOOL(IncludeRoads,Include roads,"Scan the road and trail network.",true)
            RW_A_STR(RoadTypes,Road types,"Road types to export: trail track road mainroad hidden. Hidden roads are drivable but not drawn on the map. Separate with spaces or new lines.","""trail track road mainroad hidden""")
            RW_A_NUM(RoadSimplify,Simplify tolerance,"Meters a road line may bend before a point is kept. Higher values make a smaller export.",5)

            RW_HEADING(HeadingWater,Water)
            RW_A_BOOL(IncludeWater,Include water,"Scan the sea-level waterway network.",true)
            RW_A_NUM(WaterMinDepth,Minimum water depth,"Meters below sea level for ground to count as water. Keeps flooded paddies and mudflats out of the network.",0.3)
            RW_A_NUM(WaterScanStep,Scan step,"Meters between sampled spots. 0 uses the terrain heightmap resolution. Larger is faster but misses narrow channels.",0)
            RW_A_NUM(WaterSimplify,Simplify tolerance,"Meters a water line may bend before a point is kept. Narrow channels keep tighter points automatically.",5)
            RW_A_NUM(WaterMinChannelWidth,Minimum channel width,"Meters a channel must be wide all along for a boat to pass. Narrower stretches such as field ditches are cut out of the network. Widths are measured in scan steps so set it a little above the widest boat.",10)
            RW_A_NUM(WaterMinChannelDepth,Minimum channel depth,"Meters a channel centerline must be below sea level for a boat to pass. Shallower stretches are cut out of the network. Separate from the minimum water depth which only decides where the banks are.",0.8)
            RW_A_NUM(WaterMinNetworkLength,Minimum network length,"Meters. A connected piece of waterway shorter than this in total and no wider than it is dropped as a stray ditch or pool.",600)
            RW_A_NUM(WaterMinSpurLength,Minimum spur length,"Meters. A dead-end branch shorter than this from its tip to the first junction and no wider than it is cut back to the junction. Removes bank notches and short inlets. 0 keeps every branch.",600)

            RW_HEADING(HeadingBuildings,Buildings)
            RW_A_BOOL(IncludeBuildings,Include buildings,"Scan every building and the villages they form.",true)
            RW_A_STR(BuildingTypes,Building types,"Terrain object types to scan. house building church chapel fuelstation hospital ruin bunker fortress lighthouse watertower quay viewtower. Separate with spaces or new lines.","""house building church chapel fuelstation hospital ruin""")
            RW_A_NUM(JoinDistance,Village distance,"Meters. Buildings no farther apart than this belong to one village.",60)

            RW_HEADING(HeadingFields,Fields)
            RW_A_BOOL(IncludeFields,Include fields,"Scan the map for farm fields.",true)
            RW_A_NUM(FieldScanStep,Scan step,"Meters between sampled spots. Smaller finds smaller plots and takes longer.",20)
            RW_A_NUM(FieldMinCells,Minimum cells,"A field needs at least this many sampled spots.",4)
            RW_A_NUM(FieldMaxHeightDiff,Maximum height difference,"Meters of height change allowed inside one field. 0 keeps every field.",2)
            RW_A_NUM(FieldMaxWaterDepth,Maximum water depth,"Meters below sea level. A field surface flooded up to this depth still counts as a field. Deeper water is never a field so rivers stay in the water network. On a terrain with no surface names shallow water up to this depth is taken as a paddy.",1)
            RW_A_STR(FieldSurfaces,Surface names,"Surface names that count as fields. Empty detects them from clutter and surface names. Names come from a Field Index probe. Separate with spaces or new lines.","""""")
            RW_A_STR(FieldKeywords,Keywords,"Words that mark a farm surface when no surface names are set. rice paddy crop wheat corn maize plantation. Separate with spaces or new lines.","""rice paddy crop wheat corn maize plantation""")

            RW_HEADING(HeadingFlat,Flat Areas)
            RW_A_BOOL(IncludeFlatAreas,Include flat areas,"Scan the map for ground flat enough for a composition.",true)
            RW_A_NUM(FlatMaxHeightDiff,Maximum height difference,"Meters between the highest and lowest ground inside the circle. Composition objects each sit on the ground so a gentle rise is fine and the slope test limits steep ground.",1)
            RW_A_NUM(FlatMaxSlope,Maximum slope,"Degrees. 0 skips the slope test.",8)
            RW_A_STR(FlatScanRadii,Scan radii,"Circle radii in meters to test at each spot. A radius is half the composition width so 5 8 12.5 covers compositions 10 to 25 m wide. Each site records every radius that passed. Separate with commas or spaces.","""5 8 12.5""")
            RW_A_NUM(FlatScanStep,Scan step,"Meters between tested spots. Keep it below the widest composition or small flat patches are skipped. Smaller is much slower.",20)
            RW_A_NUM(FlatSiteSpacing,Site spacing,"Meters. Passing spots closer than this to a site with an equal or larger fit are dropped so open flat ground is not listed every scan step. 0 keeps every passing spot.",50)
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Developer tool. At mission start runs the road and water network exports and the building and field and flat area map scans in one pass and copies them to the clipboard as one Map Index export for the mission planning app. Use the individual index modules to probe a spot first. Single player or a hosted session only. Remove it from real missions.";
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
            RW_A_BOOL(Debug,Debug,"Log the route and spawns to the server RPT and draw the route as a debug map marker. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingBoats,Boats)
            RW_A_STR(BoatClassnames,Boat classnames,"Boat classnames picked at random for each spawn. Separate with commas or new lines.","""vn_c_boat_01_03 vn_c_boat_01_04 vn_c_boat_01_00 vn_c_boat_01_01 vn_c_boat_01_02 vn_c_boat_02_03 vn_c_boat_02_04 vn_c_boat_02_01 vn_c_boat_02_02 vn_c_boat_08_02 vn_c_boat_07_01""")
            RW_A_STR(CrewClassnames,Crew classnames,"Civilian classes picked at random for the driver. Empty uses the default crew of each boat. Separate with commas or new lines.","""vn_c_men_22 vn_c_men_24 vn_c_men_26 vn_c_men_26 vn_c_men_28 vn_c_men_31 vn_c_men_15 vn_c_men_17 vn_c_men_01 vn_c_men_02 vn_c_men_03 vn_c_men_04""")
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
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Players higher than this do not count as on the ground. Aircraft use the air trigger radius instead.",20)
            RW_A_AIR("Meters. A player of the trigger side in a flying helicopter or plane this close spawns it at any height. 0 leaves aircraft out.")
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

            RW_HEADING(HeadingAnimals,Animals)
            RW_A_BOOL(WaterBuffalo,Water buffalo,"Place a herd on the bank of its own grid squares. Herds appear while a player is near.",true)
            RW_A_STR(BuffaloClassname,Buffalo class,"Class used for the water buffalo.","""vnx_waterbuffalo_01""")
            RW_A_NUM(BuffaloMin,Minimum buffalo,"Fewest animals in a herd.",1)
            RW_A_NUM(BuffaloMax,Maximum buffalo,"Most animals in a herd.",2)
            RW_A_NUM(BuffaloShoreMin,Minimum bank distance,"Meters inland from the water.",1)
            RW_A_NUM(BuffaloShoreMax,Maximum bank distance,"Meters inland from the water.",2)
            RW_A_NUM(BuffaloSearch,Bank search,"Meters to look for land. A point with no land this close gets no animals.",50)
            RW_A_BOOL(Seagulls,Seagulls,"Place a flock on the bank 2 m inland in its own grid squares. The birds then fly over the water.",true)
            RW_A_STR(SeagullClassname,Seagull class,"Class used for the seagulls.","""Seagull""")
            RW_A_NUM(SeagullCount,Seagulls in a flock,"How many birds a flock has.",6)
            RW_A_NUM(SeagullChance,Seagull chance,"Percent. A flock square rolls once.",50)
            RW_A_NUM(AnimalSpacing,Animal spacing,"Meters. Each square of this size gets one herd or one flock. Lanes that use the same size share those squares.",1000)
            RW_A_NUM(AnimalRadius,Animal distance,"Meters. Animals appear while a player is this close and leave once every player is 200 m further away.",1000)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Spawns civilian boats that follow an exact route of waypoints, one way or in a loop, and flee when shot at. Water buffalo and seagulls use separate grid squares on the banks while a player is near, and the birds then fly over the water. Reports spawns, losses and who killed the crews in the export. Lanes can also be created from rw_import.txt with waterwayAmbience instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_CivilianTraffic
    class RW_Core_CivilianTraffic: Module_F {
        scope = 2;
        displayName = "Civilian Traffic";
        category = "RW_Ambience";
        function = "RW_fnc_moduleCivilianTraffic";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(TrafficId,ID,"Names this traffic in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            class Mode: Combo {
                property = RW_PROP(Mode);
                displayName = "Mode";
                tooltip = "Random keeps single vehicles driving inside the trigger area. Route sends each vehicle along a road route from the start to the end.";
                typeName = "STRING";
                defaultValue = """random""";
                class Values {
                    class Random { name = "Random"; value = "random"; };
                    class Route { name = "Route"; value = "route"; };
                };
            };
            RW_A_BOOL(Debug,Debug,"Log spawns to the server RPT and draw the zone or the route as a debug map marker. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingVehicles,Vehicles)
            RW_A_STR(VehicleClassnames,Vehicle classnames,"Land vehicle classnames picked at random for each spawn. Separate with commas or new lines.","""vn_c_bicycle_01 vn_c_bicycle_02 vn_c_car_01_01 vn_c_car_03_01 vn_c_car_02_01 vn_c_wheeled_m151_02 vn_c_wheeled_m151_01 vn_c_car_01_02 vn_c_car_04_01""")
            RW_A_STR(DriverClassnames,Driver classnames,"Civilian classes picked at random for the driver. Empty uses the default crew of each vehicle. Separate with commas or new lines.","""vn_c_men_22 vn_c_men_24 vn_c_men_26 vn_c_men_26 vn_c_men_28 vn_c_men_31 vn_c_men_15 vn_c_men_17 vn_c_men_01 vn_c_men_02 vn_c_men_03 vn_c_men_04""")
            RW_A_NUM(SpeedLimit,Speed limit,"km/h. Drivers also stay at a limited pace.",50)

            RW_HEADING(HeadingRoads,Roads)
            RW_A_STR(RouteTypes,Road types,"Road types traffic may drive: mainroad road track trail hidden. Hidden roads are not drawn on the map. Most SOG maps draw almost every road as hidden. Separate with spaces or new lines.","""mainroad road track hidden""")
            RW_A_NUM(SnapRadius,Search radius,"Meters to look for a road at a route start or end or when a vehicle picks its next trip.",200)

            RW_HEADING(HeadingRandom,Random zone)
            RW_A_NUM(TripMin,Minimum trip,"Meters. A vehicle prefers a trip at least this long and stops early at the edge of the area.",400)
            RW_A_NUM(TripMax,Maximum trip,"Meters.",1200)
            RW_A_NUM(HaltChance,Stop chance,"Chance from 0 to 1 that a vehicle waits at the end of a trip before driving again.",0.25)
            RW_A_NUM(HaltMin,Minimum stop,"Seconds.",20)
            RW_A_NUM(HaltMax,Maximum stop,"Seconds.",60)

            RW_HEADING(HeadingRoute,Route)
            RW_A_STR(StartGrid,Start,"Empty starts on the road nearest this module. edge starts at the map edge road nearest this module. Or a marker name or an 8-digit grid. Route mode only.","""""")
            RW_A_STR(PoiGrid,Points of interest,"Optional marker names or 8-digit grids the vehicle stops at on the way in the order listed. Separate with commas or new lines. Route mode only.","""""")
            RW_A_NUM(PoiHalt,Point of interest halt,"Seconds the vehicle stops at each point of interest. Route mode only.",30)
            RW_A_STR(EndGrid,End,"edge ends at a map edge road far from the start. Or a marker name or an 8-digit grid. The vehicle is deleted at the end. Route mode only.","""edge""")
            class RouteMode: Combo {
                property = RW_PROP(RouteMode);
                displayName = "Route mode";
                tooltip = "One way deletes the vehicle at the end once no players are near. Return drives the same roads back to the start and is then deleted. Route mode only.";
                typeName = "STRING";
                defaultValue = """oneWay""";
                class Values {
                    class OneWay { name = "One way"; value = "oneWay"; };
                    class Return { name = "Return"; value = "return"; };
                };
            };

            RW_HEADING(HeadingSpawn,Spawning)
            class SpawnMode: Combo {
                property = RW_PROP(SpawnMode);
                displayName = "Spawn mode";
                tooltip = "Trigger spawns when the trigger side comes near the module. Timer spawns after the spawn delay and a random zone then stays active.";
                typeName = "STRING";
                defaultValue = """trigger""";
                class Values {
                    class Trigger { name = "Trigger"; value = "trigger"; };
                    class Timer { name = "Timer"; value = "timer"; };
                };
            };
            RW_A_SIDE(TriggerSide,Trigger side,"Traffic spawns when this side enters the trigger. Vehicles are not deleted while players of this side are near.","""west""")
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters. In random mode this is also the area the vehicles stay inside.",600)
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Players higher than this do not count as on the ground. Aircraft use the air trigger radius instead.",30)
            RW_A_AIR("Meters. A player of the trigger side in a flying helicopter or plane this close spawns it at any height. 0 leaves aircraft out.")
            RW_A_NUM(SpawnDelay,Spawn delay,"Seconds after mission start before a timer zone starts.",0)
            RW_A_BOOL(Repeat,Repeat,"Keep spawning vehicles. Each waits until fewer than the maximum are out and then the repeat interval. In trigger mode the trigger is armed again.",true)
            RW_A_NUM(RepeatInterval,Repeat interval,"Seconds between vehicles.",20)
            RW_A_NUM(MaxActive,Maximum alive,"Vehicles from this module driving at the same time.",4)
            RW_A_NUM(MinSpawnDistance,Minimum spawn distance,"Meters. A vehicle does not spawn while a player is this close to the spot.",250)

            RW_HEADING(HeadingEnd,End)
            RW_A_NUM(DeleteSafeDistance,Delete distance,"Meters. A finished or stuck vehicle is deleted only once no player of the trigger side is this close. A shot or taken vehicle is never deleted.",500)
            RW_A_NUM(StuckTime,Stuck time,"Seconds without getting closer to the next waypoint before a vehicle counts as stuck.",60)
            RW_A_NUM(QuietTime,Quiet time,"Seconds after the last nearby shot before a stopped driver drives again.",25)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Spawns single civilian vehicles on the roads. Random keeps them driving inside the area while the trigger side is near. Route sends each one along a planned road route from a start to an end one way or back again. A vehicle that is shot or taken is left where it is. Reports spawns losses and who killed the drivers in the export. Traffic can also be created from rw_import.txt with civilianTraffic instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_CivilianTrailPatrol
    class RW_Core_CivilianTrailPatrol: Module_F {
        scope = 2;
        displayName = "Civilian Trail Patrol";
        category = "RW_Ambience";
        function = "RW_fnc_moduleCivilianTrailPatrol";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(PatrolId,ID,"Names this patrol in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_BOOL(Debug,Debug,"Log the route and spawns to the server RPT and draw the route as a debug map marker. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingUnits,Units)
            RW_A_STR(UnitClassnames,Unit classnames,"Civilian classnames picked at random for each man. A name listed twice is picked twice as often. Any weapons they carry are taken away. Separate with spaces or new lines.","""C_hssn_vnciv_elder_01 C_hssn_vnciv_man_02 C_hssn_vnciv_man_03 C_hssn_vnciv_man_04 C_hssn_vnciv_man_05 C_hssn_vnciv_man_06 C_hssn_vnciv_man_07 C_hssn_vnciv_man_08 C_hssn_vnciv_man_09 C_hssn_vnciv_man_10 C_hssn_vnciv_man_11 C_hssn_vnciv_man_12 vn_c_men_22 vn_c_men_13 vn_c_men_23 vn_c_men_24 vn_c_men_26 vn_c_men_28 vn_c_men_14 vn_c_men_16 vn_c_men_20 vn_c_men_07 vn_c_men_08 vn_c_men_04 vn_c_men_03 vn_c_men_03 vn_c_men_01 vn_c_men_09 vn_c_men_10 vn_c_men_12 vn_c_men_11""")
            RW_A_NUM(MinGroupSize,Minimum group size,"",1)
            RW_A_NUM(MaxGroupSize,Maximum group size,"",3)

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
            RW_A_STR(RouteTypes,Route types,"Road types the civilians may walk: trail track road mainroad hidden. Hidden roads are not drawn on the map. Separate with spaces or new lines.","""trail track hidden""")
            RW_A_NUM(MaxRouteLength,Maximum route length,"Meters of trail in the route.",1500)
            RW_A_NUM(SnapRadius,Search radius,"Meters from the module to look for a trail.",100)
            RW_A_NUM(WaypointSpacing,Waypoint spacing,"Meters between waypoints on straight trail. Closer waypoints keep the group on the trail.",40)
            RW_A_NUM(CompletionRadius,Waypoint radius,"Meters. Small values keep the group from cutting corners.",8)
            RW_A_NUM(EndPauseMin,Minimum end pause,"Seconds the group waits at each end of the route.",15)
            RW_A_NUM(EndPauseMax,Maximum end pause,"Seconds.",45)
            class Behaviour: Combo {
                property = RW_PROP(Behaviour);
                displayName = "Behaviour";
                tooltip = "Careless keeps walking whatever happens. Safe and Aware let the civilians react to danger.";
                typeName = "STRING";
                defaultValue = """SAFE""";
                class Values {
                    class Careless { name = "Careless"; value = "CARELESS"; };
                    class Safe { name = "Safe"; value = "SAFE"; };
                    class Aware { name = "Aware"; value = "AWARE"; };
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
            RW_A_BOOL(Cached,Cached,"On keeps the civilians walking their route as data while no player is near. They set off at mission start and come onto the map when the trigger side is within the trigger radius of where they are. Spawn mode is not used.",true)
            RW_A_NUM(CachedSpeed,Cached speed,"km/h the civilians walk while they are off the map.",4)
            class SpawnMode: Combo {
                property = RW_PROP(SpawnMode);
                displayName = "Spawn mode";
                tooltip = "Trigger spawns when the trigger side comes near the module. Timer spawns after the spawn delay. Not used when Cached is on.";
                typeName = "STRING";
                defaultValue = """trigger""";
                class Values {
                    class Trigger { name = "Trigger"; value = "trigger"; };
                    class Timer { name = "Timer"; value = "timer"; };
                };
            };
            class ActiveTime: Combo {
                property = RW_PROP(ActiveTime);
                displayName = "Active time";
                tooltip = "Day and night walks in either light. Day walks only while it is light. Night walks only while it is dark. See Leave after hours.";
                typeName = "STRING";
                defaultValue = """day""";
                class Values {
                    class Both { name = "Day and night"; value = "both"; };
                    class Day { name = "Day"; value = "day"; };
                    class Night { name = "Night"; value = "night"; };
                };
            };
            RW_A_BOOL(LeaveAfterHours,Leave after hours,"With Active time set to Day or Night the group leaves once those hours end. Off the map it is simply gone. On the map it walks to the nearest end of its trail and is removed once no player is near. With Cached on a new group sets off when the hours start again. With Cached off that needs Repeat. Off keeps a group walking until it dies.",true)
            RW_A_SIDE(TriggerSide,Trigger side,"The civilians spawn when this side enters the trigger. This side is also the one whose sightings are reported. Civilian is not allowed.","""west""")
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters. With Cached on it is measured from the group and the group leaves the map again 200 m further out.",500)
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Players higher than this do not count as on the ground. Aircraft use the air trigger radius instead.",20)
            RW_A_AIR("Meters. A player of the trigger side in a flying helicopter or plane this close spawns it at any height and keeps it on the map until 200 meters further out. 0 leaves aircraft out.")
            RW_A_NUM(SpawnDelay,Spawn delay,"Seconds after mission start before a timer or cached group sets off.",0)
            RW_A_BOOL(Repeat,Repeat,"Keep spawning new groups. Each waits until fewer than the maximum are alive and then the repeat interval. In trigger mode the trigger is armed again.",false)
            RW_A_NUM(RepeatInterval,Repeat interval,"Seconds.",600)
            RW_A_NUM(MaxActive,Maximum alive,"Groups from this module alive at the same time.",1)

            RW_HEADING(HeadingDetection,Detection)
            RW_A_NUM(DetectionThreshold,Detection threshold,"The civilians count as having seen the trigger side once they know about one of its men this well. The scale is 0 to 4; higher needs a clearer sighting.",1.5)
            RW_A_BOOL(DetectAI,Detect AI,"Off reports sightings of players of the trigger side only. On also reports their AI units. On costs more performance.",false)

            RW_HEADING(HeadingPerformance,Performance)
            RW_A_BOOL(DynamicSimulation,Use dynamic simulation,"Freeze the group while no player is near. The distance is the Dynamic Simulation setting in the Eden scenario attributes. Not used when Cached is on.",true)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Spawns a small group of unarmed civilians that walks the trail nearest to this module either out and back or around a loop. It works like a Foot Patrol but the civilians never fire and carry no intel. Reports in the export how many were killed and by which side and where they saw the trigger side. Civilian trail patrols can also be created from rw_import.txt with civilianTrailPatrol instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_CivilianActivity
    class RW_Core_CivilianActivity: Module_F {
        scope = 2;
        displayName = "Civilian Activity";
        category = "RW_Systems";
        function = "RW_fnc_moduleCivilianActivity";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(CivilianActivityId,ID,"Names this village in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_BOOL(Debug,Debug,"Log the village to the server RPT and draw its radius and homes and fields and fishing spots as debug map markers. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingVillage,Village)
            RW_A_NUM(Radius,Village radius,"Meters from the module. Homes inside this radius house the civilians. Minimum 30.",150)
            RW_A_NUM(MaxCivilians,Maximum civilians,"The most residents this village has. The count is also limited by homes times people per home.",20)
            RW_A_NUM(PeoplePerHome,People per home,"Residents planned for each home. Each takes a different position inside the house as a bed.",2)
            RW_A_STR(CivilianClassnames,Civilian classnames,"Shared infantry classnames used when a job has none of its own. Separate with spaces or new lines.","""vn_c_men_22 vn_c_men_24 vn_c_men_26 vn_c_men_26 vn_c_men_28 vn_c_men_31 vn_c_men_15 vn_c_men_17 vn_c_men_01 vn_c_men_02 vn_c_men_03 vn_c_men_04""")
            RW_A_BOOL(DynamicSimulation,Use dynamic simulation,"Freeze the civilians while no player is near. They already only exist while the trigger side is near the village.",false)

            RW_HEADING(HeadingJobs,Jobs)
            RW_A_NUM(FieldWorkerShare,Field worker share,"Weight of field workers when jobs are handed out. They need fields below. Without fields their share goes to the other jobs.",50)
            RW_A_NUM(FishermanShare,Fisherman share,"Weight of fishermen. They need fishing spots below. Without spots their share goes to the other jobs.",20)
            RW_A_NUM(WandererShare,Wanderer share,"Weight of wanderers. They have no workplace and walk between villages.",10)
            RW_A_NUM(WanderRange,Wander range,"Meters. Wanderers walk to other Civilian Activity villages within this distance when a foot route can reach them.",2000)
            RW_A_STR(FishermanClassnames,Fisherman classnames,"Infantry classnames for fishermen. Empty uses the shared civilian classnames. Separate with spaces or new lines.","""vn_c_men_23 vn_c_men_27 vn_c_men_20 vn_c_men_22 vn_c_men_26 vn_c_men_28 vn_c_men_29 vn_c_men_30 vn_c_men_31 vn_c_men_15 vn_c_men_17 vn_c_men_18 vn_c_men_01 vn_c_men_02 vn_c_men_03 vn_c_men_04""")
            RW_A_STR(FieldWorkerClassnames,Field worker classnames,"Infantry classnames for field workers. Empty uses the shared civilian classnames. Separate with spaces or new lines.","""vn_c_men_25 vn_c_men_32 vn_c_men_05 vn_c_men_08 vn_c_men_09 vn_c_men_10 vn_c_men_11 vn_c_men_12""")
            RW_A_STR(WandererClassnames,Wanderer classnames,"Infantry classnames for wanderers. Empty uses the shared civilian classnames. Separate with spaces or new lines.","""vn_c_men_13 vn_c_men_23 vn_c_men_27 vn_c_men_19 vn_c_men_18""")
            class Fields: Edit {
                property = RW_PROP(Fields);
                control = "EditMulti5";
                displayName = "Fields";
                tooltip = "Names of rectangle area markers that are fields. Field workers walk around inside them. Farmland within 1 km is added as well. Separate with commas or new lines. Empty still finds farmland.";
                typeName = "STRING";
                defaultValue = """""";
            };
            class FishingSpots: Edit {
                property = RW_PROP(FishingSpots);
                control = "EditMulti5";
                displayName = "Fishing spots";
                tooltip = "Marker names or 8-digit grids where fishermen stand. Up to the fishing object count of shore sites within 500 m are added 4 m back from the water and the objects are placed on them. Fishermen work beside those objects. Separate with commas or new lines.";
                typeName = "STRING";
                defaultValue = """""";
            };
            RW_A_BOOL(SpawnFishingObjects,Spawn fishing objects,"Place boats and cages along the shore 4 m from the water. Leave off when the map already has them.",false)
            RW_A_NUM(FishingObjectCount,Fishing objects,"How many fishing objects are placed along the shore. They are spaced at least 20 m apart.",4)
            RW_A_STR(FishingObjectClassnames,Fishing object classnames,"Static object classnames picked at random along the shore. Separate with spaces or new lines.","""land_fishinggear_01_f land_fishinggear_02_f land_cages_f land_crabcages_f land_vn_boat_01_abandoned_blue_f land_vn_boat_01_abandoned_red_f land_rowboat_v3_f land_rowboat_v2_f land_rowboat_v1_f""")
            RW_A_BOOL(SpawnFieldObjects,Spawn field objects,"Place carts and stalls inside each field.",true)
            RW_A_NUM(FieldObjectCount,Objects per field,"How many field objects are placed in each field.",2)
            RW_A_STR(FieldObjectClassnames,Field object classnames,"Static object classnames picked at random inside each field. Separate with spaces or new lines.","""land_vn_woodencart_f land_stallwater_f land_crateswooden_f land_sacks_goods_f csjcartempty plough rice_plough ganh_hang_rong""")

            RW_HEADING(HeadingRoutine,Routine)
            RW_A_NUM(WakeOffset,Wake offset,"Hours after sunrise that residents wake and go to work.",0.5)
            RW_A_NUM(BedOffset,Bed offset,"Hours after sunset that residents go home and sleep.",1.5)
            RW_A_NUM(Jitter,Time spread,"Hours. Each resident adds a random amount up to this to the wake and bed offsets so the village does not move at once.",0.5)
            RW_A_STR(SleepAnimations,Sleep animations,"Moves played while a resident sleeps. One is picked at random and re-applied so he stays lying down. A name that is not a move is ignored. Separate with commas or spaces or new lines.","""ainjppnemstpsnonwnondnon_injuredhealed""")
            RW_A_STR(SleepMatClassnames,Sleeping mat classnames,"Unsung objects laid under a sleeping resident. One is picked at random. Empty uses no mat. Separate with spaces or new lines.","""uns_mat1 uns_mat2 uns_mat3 uns_mat4 mat_hay""")
            RW_A_STR(WorkAnimations,Work animations,"Moves played while a field worker works. One is picked at random and re-applied so he stays kneeling. Empty means he just stands. Separate with commas or spaces or new lines.","""ainvpknlmstpsnonwnondnon_medic_1 ainvpknlmstpsnonwnondnon_medic0 ainvpknlmstpslaywnondnon_medic acts_carfixingwheel""")
            RW_A_STR(FishingAnimations,Fishing animations,"Moves played while a fisherman fishes. One is picked at random and re-applied. Empty means he just stands. Separate with commas or spaces or new lines.","""ainvpknlmstpslaywnondnon_medic""")
            RW_A_NUM(WorkMoveInterval,Work move interval,"Seconds a field worker works in one spot before he moves to another part of the field. Minimum 10.",40)
            RW_A_NUM(PanicTime,Panic time,"Seconds residents stay home after gunfire within 100 m. Combat within 300 m lets them run and they walk again after this long with no combat. 0 means they run only while the combat is there and they do not go home.",120)
            class WalkSpeed: Combo {
                property = RW_PROP(WalkSpeed);
                displayName = "Walk speed";
                tooltip = "Limited is a slow walk. Normal is a brisk walk. Civilians walk until combat within 300 m lets them run.";
                typeName = "STRING";
                defaultValue = """limited""";
                class Values {
                    class Limited { name = "Limited"; value = "limited"; };
                    class Normal { name = "Normal"; value = "normal"; };
                };
            };

            RW_HEADING(HeadingActivation,Activation)
            RW_A_SIDE(TriggerSide,Trigger side,"The village comes alive when this side is near and is taken away when it has left.","""west""")
            RW_A_NUM(ActivateRadius,Activate radius,"Meters from the module. Residents spawn once a player of the trigger side is this close. Aircraft above the trigger height do not count.",2000)
            RW_A_NUM(DeactivateRadius,Deactivate radius,"Meters. Residents are deleted once no player of the trigger side is this close. At least 50 more than the activate radius.",2500)
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Players higher than this do not count as on the ground. Aircraft use the air trigger radius instead.",30)
            RW_A_AIR("Meters. A player of the trigger side in a flying helicopter or plane this close wakes the village at any height and keeps it awake until 200 meters further out. 0 leaves aircraft out.")

            RW_HEADING(HeadingTalk,Talking)
            RW_A_BOOL(TalkEnabled,Talking,"Players can ask a resident about the area with an ACE interaction.",true)
            RW_A_NUM(TalkChance,Knowledge chance,"Percent of the residents who are willing that know something useful. The rest know nothing.",50)
            RW_A_NUM(RefuseChance,Refuse chance,"Percent of the residents who refuse to get involved.",20)
            RW_A_NUM(IntelRange,Intel range,"Meters from the resident. He only tells about objectives and soldiers this close.",1500)
            RW_A_NUM(IntelPrecision,Intel precision,"Meters. Distances are rounded to this and the grid square is as coarse. 1000 or more gives a 4-digit grid and 100 or more a 6-digit grid.",200)
            RW_A_SIDE(OpforSide,OPFOR side,"The side whose soldiers residents report seeing.","""east""")
            class NoInfoReplies: Edit {
                property = RW_PROP(NoInfoReplies);
                control = "EditMulti5";
                displayName = "Nothing to say replies";
                tooltip = "What a resident says when he knows nothing. One reply per line and one is picked at random. Empty uses the built-in replies.";
                typeName = "STRING";
                defaultValue = """""";
            };
            class RefuseReplies: Edit {
                property = RW_PROP(RefuseReplies);
                control = "EditMulti5";
                displayName = "Refusal replies";
                tooltip = "What a resident says when he refuses to get involved. One reply per line and one is picked at random. Empty uses the built-in replies.";
                typeName = "STRING";
                defaultValue = """""";
            };

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Populates one village with civilians. Place it in the village. Residents sleep inside the homes within the radius and go to work at sunrise as field workers or fishermen or wanderers and go home again at night. A light shows in a house at night while a resident is home. They walk unless combat is within 300 m. Fishermen work the shore within 500 m and boats and cages are placed along it. Wanderers only walk to a village they can reach on foot. They only exist while the trigger side is near. Carts and stalls are placed in each field. Players can ask a resident about the area with an ACE interaction. What he says comes from the live mission: open objectives and OPFOR soldiers nearby with a vague direction and distance. Reports the civilians killed by side and what residents told players in the export. Villages can also be created from rw_import.txt with civilianActivity instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_AmbientSound
    class RW_Core_AmbientSound: Module_F {
        scope = 2;
        displayName = "Ambient Sound";
        category = "RW_Ambience";
        function = "RW_fnc_moduleAmbientSound";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(AmbientSoundId,ID,"Names this zone. Leave empty to use the 8-digit grid of the module. The name must be unique across every RW system.","""""")
            RW_A_BOOL(Debug,Debug,"Log each sound to the server RPT and draw the zone on the debug map. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingTrigger,Trigger)
            RW_A_SIDE(TriggerSide,Trigger side,"Whose presence can set the sound off.","""west""")
            class TriggerTarget: Combo {
                property = RW_PROP(TriggerTarget);
                displayName = "Trigger target";
                tooltip = "Players only ignores AI. AI only ignores players. Both accepts either.";
                typeName = "STRING";
                defaultValue = """players""";
                class Values {
                    class Players { name = "Players only"; value = "players"; };
                    class AI { name = "AI only"; value = "ai"; };
                    class Both { name = "Players and AI"; value = "both"; };
                };
            };
            RW_A_NUM(Radius,Radius,"Meters around the module.",50)
            RW_A_NUM(Height,Height,"Meters above the ground. Units higher than this do not set the sound off.",10)
            RW_A_NUM(Cooldown,Cooldown,"Seconds before this zone can play again. Starts when the sound is scheduled.",60)
            RW_A_NUM(Delay,Delay,"Seconds before the sound plays. A random extra wait of up to half this is added.",10)

            RW_HEADING(HeadingSound,Sound)
            RW_A_BOOL(MonkeySounds,Monkey sounds,"Play the built-in monkey calls.",true)
            RW_A_NUM(Volume,Volume,"Loudness from 0 to 2. 1 is normal.",1)
            RW_A_NUM(SoundDistance,Audible distance,"Meters. How far the sound can be heard.",100)
            RW_A_NUM(OriginDistance,Origin distance,"Meters from the unit that set it off. The direction is random.",5)
            RW_A_NUM(OriginHeight,Origin height,"Meters above that unit.",4)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Plays one 3D wildlife sound when the trigger side enters the area. The sound is placed near the unit that set it off. Monkey calls play when that option is on. Zones can also be created from rw_import.txt with ambientSound instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_LandAnimals
    class RW_Core_LandAnimals: Module_F {
        scope = 2;
        displayName = "Land Animals";
        category = "RW_Ambience";
        function = "RW_fnc_moduleLandAnimals";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(LandAnimalsId,ID,"Names this system. Leave empty to use the 8-digit grid of the module. The name must be unique across every RW system.","""""")
            RW_A_BOOL(Debug,Debug,"Log each flock to the server RPT and draw it on the debug map. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingPlacement,Placement)
            RW_A_NUM(AnimalSpacing,Animal spacing,"Meters. Each square of this size is rolled once.",1000)
            RW_A_NUM(AnimalRadius,Animal distance,"Meters. Animals appear while a player is this close and leave once every player is 200 m further away.",800)

            RW_HEADING(HeadingFarm,Farmland)
            RW_A_NUM(FieldChance,Field chance,"Percent. A square with farmland places a flock this often.",40)
            RW_A_NUM(ChickenShare,Chicken share,"Percent of farmland flocks that are chickens. The rest are goats.",50)
            RW_A_NUM(HenMin,Minimum hens,"Fewest hens in a flock. One cock is added.",4)
            RW_A_NUM(HenMax,Maximum hens,"Most hens in a flock. One cock is added.",6)
            RW_A_NUM(GoatMin,Minimum goats,"Fewest goats in a flock.",2)
            RW_A_NUM(GoatMax,Maximum goats,"Most goats in a flock.",4)
            RW_A_STR(HenClassname,Hen class,"Class used for the hens.","""Hen_random_F""")
            RW_A_STR(CockClassname,Cock class,"Class used for the cock in a flock.","""Cock_random_F""")
            RW_A_STR(GoatClassname,Goat class,"Class used for the goats.","""Goat_random_F""")

            RW_HEADING(HeadingJungle,Jungle)
            RW_A_NUM(JungleChance,Jungle chance,"Percent. A square of jungle places a pack this often.",25)
            RW_A_NUM(DogMin,Minimum dogs,"Fewest dogs in a pack.",3)
            RW_A_NUM(DogMax,Maximum dogs,"Most dogs in a pack.",5)
            RW_A_STR(DogClassname,Dog class,"Class used for the dogs.","""Fin_random_F""")

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Places chickens and goats on farmland and packs of dogs in jungle while a player is near. One module covers the whole map and a second one is ignored. Seagulls and water buffalo stay on Waterway Ambience. Nothing is written to the export. Can also be created from rw_import.txt with a landAnimals instruction.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_PerfMonitor
    class RW_Core_PerfMonitor: Module_F {
        scope = 2;
        displayName = "Performance Monitoring";
        category = "RW_AdminTools";
        function = "RW_fnc_modulePerfMonitor";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingLive,Live View)
            RW_A_NUM(UpdateInterval,Update interval,"Seconds between updates for admins watching the live view. Minimum 1.",5)
            RW_A_BOOL(IncludeHeadless,Include headless clients,"Ask each headless client for its frame rate and AI counts.",true)
            RW_A_BOOL(IncludeSystems,Include RW systems,"Count the groups and units and vehicles of each active RW system that spawns AI. AI no system tagged are counted as Other AI.",true)

            RW_HEADING(HeadingLog,RPT Log)
            RW_A_BOOL(LogToRpt,Log to RPT,"Write a summary to the server RPT from mission start even when no admin is watching.",true)
            RW_A_NUM(RptInterval,Log interval,"Seconds between RPT summaries.",60)
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Admin tool. Logged-in admins type #rwperf to turn a live performance view on or off, or #rwperf snap for a one-off snapshot. With ACE loaded the same options are in the self-interaction menu. Shows frame rate, AI and script counts for the server and each headless client, world counts and active RW systems, and writes a summary to the server RPT.";
        };
    };
#undef RW_MODULE

    class RW_Core_Debug: Module_F {
        scope = 2;
        displayName = "Debug";
        category = "RW_AdminTools";
        function = "RW_fnc_moduleDebug";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Admin tool. Place one to turn on Debug in every RW module of the mission, including modules created from rw_import.txt, without ticking each one. Debug writes each system's log to the RPT and draws its map markers: objective sites and their status, routes, armed spawn triggers and tracker trails. Logged-in admins type #rwdebug or use the ACE self-interaction menu to show or hide the markers on their own map. In single player they show automatically.";
        };
    };

#define RW_MODULE RW_Core_Destroy
    class RW_Core_Destroy: Module_F {
        scope = 2;
        displayName = "Destroy";
        category = "RW_Objectives";
        function = "RW_fnc_moduleDestroy";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(DestroyId,ID,"Names this objective in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_BOOL(Debug,Debug,"Log the setup and spawn to the server RPT and draw its debug map markers. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingSite,Site)
            RW_A_STR(TargetClass,Target classname,"The object players must destroy. If the composition has more than one of this class mark the target with true as its fourth value.","""Box_East_Ammo_F""")
            RW_A_STR(Inventory,Inventory,"Item or weapon or magazine or backpack classnames. When any are listed the target is emptied and holds only these. Repeat a classname to add more than one. Empty keeps the default contents. Separate with commas or new lines.","""vn_rpd_100_mag vn_rpg2_mag vn_rpg2_mag vn_rgd33_grenade_mag""")
            class Composition: Edit {
                property = RW_PROP(Composition);
                control = "EditMulti5";
                displayName = "Composition";
                tooltip = "Paste composition data: BIS_fnc_objectsGrabber output, or a list of [classname, [x, y, z], direction] entries with an optional fourth value true marking the target. Offsets are meters from the module with the site facing north; z is height above ground. The site turns with the module. Empty spawns only the target at the module.";
                typeName = "STRING";
                defaultValue = """""";
            };
            RW_A_NUM(ClearRadius,Clear radius,"Meters around the module where trees and bushes and rocks and walls are hidden when the site spawns. Buildings are kept. 0 clears nothing.",15)
            RW_A_BOOL(DisableSimulation,Freeze dressing,"Disable simulation on every composition object except the target. Saves performance. Frozen objects do not move or fall over.",true)

            RW_HEADING(HeadingSpawn,Spawning)
            class SpawnMode: Combo {
                property = RW_PROP(SpawnMode);
                displayName = "Spawn mode";
                tooltip = "Trigger spawns the site when the trigger side comes near the module. Timer spawns it after the spawn delay.";
                typeName = "STRING";
                defaultValue = """trigger""";
                class Values {
                    class Trigger { name = "Trigger"; value = "trigger"; };
                    class Timer { name = "Timer"; value = "timer"; };
                };
            };
            RW_A_SIDE(TriggerSide,Trigger side,"The site spawns when this side enters the trigger. This side is also the enemy that the defenders detect and whose kills they count.","""west""")
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters. Keep it beyond view of the site so players do not see it appear.",800)
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Players higher than this do not count as on the ground. Aircraft use the air trigger radius instead.",20)
            RW_A_AIR("Meters. A player of the trigger side in a flying helicopter or plane this close spawns it at any height. 0 leaves aircraft out.")
            RW_A_NUM(SpawnDelay,Spawn delay,"Seconds after mission start before a timer site spawns.",0)

            RW_OBJ_DEFENDERS_LISTS("""O_hssn_nlf68_squadleader_ak_localforce O_hssn_nlf68_squadleader_mat49_localforce O_hssn_nlf68_rifleman_m1garand_localforce O_hssn_nlf68_rifleman_m1carbine_localforce O_hssn_nlf68_squadleader_mat49_localforce O_hssn_nlf68_rifleman_m1carbine_localforce O_hssn_nlf68_rifleman_k98k_localforce""","""O_hssn_nlf68_squadleader_ak_localforce O_hssn_nlf68_squadleader_mat49_localforce O_hssn_nlf68_rifleman_m1garand_localforce O_hssn_nlf68_rifleman_m1carbine_localforce O_hssn_nlf68_squadleader_mat49_localforce O_hssn_nlf68_rifleman_m1carbine_localforce O_hssn_nlf68_rifleman_k98k_localforce""",0,0)
            RW_INTEL_DROPS_DEF(0,"""O_hssn_nlf68_squadleader_ak_localforce O_hssn_nlf68_squadleader_mat49_localforce O_hssn_nlf68_rifleman_m1garand_localforce O_hssn_nlf68_rifleman_m1carbine_localforce O_hssn_nlf68_squadleader_mat49_localforce O_hssn_nlf68_rifleman_m1carbine_localforce O_hssn_nlf68_rifleman_k98k_localforce""")
            RW_OBJ_SMELL(100)
            RW_BAD_CIVI
            RW_BOOBY_TRAPS

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Objective. Spawns a site at this module with a target object players must destroy, guarded by sentries and patrols. It can also hide bad civis who draw a pistol at close range. Players nearing it may smell it first. With Booby traps on it also lays a ring of traps just outside the cleared ground and counts how many detonate or are disarmed. Reports in the export whether it was destroyed, by whom and when, and the defenders' detections, losses and kills. A site destroyed in an earlier cycle spawns already destroyed without defenders. Objectives can also be created from rw_import.txt with destroy instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_DestroyComms
    class RW_Core_DestroyComms: Module_F {
        scope = 2;
        displayName = "Destroy Comms";
        category = "RW_Objectives";
        function = "RW_fnc_moduleDestroyComms";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(DestroyCommsId,ID,"Names this objective in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_BOOL(Debug,Debug,"Log the setup and spawn and each silenced Reinforcements zone to the server RPT and draw its debug map markers. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingSite,Site)
            RW_A_STR(TargetClass,Target classname,"The radio tower or radio players must destroy. It must be an object that can be destroyed. If the composition has more than one of this class mark the target with true as its fourth value.","""Land_TTowerSmall_1_F""")
            class Composition: Edit {
                property = RW_PROP(Composition);
                control = "EditMulti5";
                displayName = "Composition";
                tooltip = "Paste composition data: BIS_fnc_objectsGrabber output, or a list of [classname, [x, y, z], direction] entries with an optional fourth value true marking the target. Offsets are meters from the module with the site facing north; z is height above ground. The site turns with the module. Empty spawns only the target at the module.";
                typeName = "STRING";
                defaultValue = """""";
            };
            RW_A_NUM(ClearRadius,Clear radius,"Meters around the module where trees and bushes and rocks and walls are hidden when the site spawns. Buildings are kept. 0 clears nothing.",15)
            RW_A_BOOL(DisableSimulation,Freeze dressing,"Disable simulation on every composition object except the target. Saves performance. Frozen objects do not move or fall over.",true)

            RW_HEADING(HeadingComms,Comms)
            RW_A_NUM(CommsRadius,Comms radius,"Meters from the target. Once it is destroyed every Reinforcements zone whose trigger radius reaches inside this circle stops calling for help. 0 cuts only zones that reach the target itself.",1000)

            RW_HEADING(HeadingSpawn,Spawning)
            class SpawnMode: Combo {
                property = RW_PROP(SpawnMode);
                displayName = "Spawn mode";
                tooltip = "Trigger spawns the site when the trigger side comes near the module. Timer spawns it after the spawn delay.";
                typeName = "STRING";
                defaultValue = """trigger""";
                class Values {
                    class Trigger { name = "Trigger"; value = "trigger"; };
                    class Timer { name = "Timer"; value = "timer"; };
                };
            };
            RW_A_SIDE(TriggerSide,Trigger side,"The site spawns when this side enters the trigger. This side is also the enemy that the defenders detect and whose kills they count.","""west""")
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters. Keep it beyond view of the site so players do not see it appear.",800)
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Players higher than this do not count as on the ground. Aircraft use the air trigger radius instead.",20)
            RW_A_AIR("Meters. A player of the trigger side in a flying helicopter or plane this close spawns it at any height. 0 leaves aircraft out.")
            RW_A_NUM(SpawnDelay,Spawn delay,"Seconds after mission start before a timer site spawns.",0)

            RW_OBJ_DEFENDERS("""""")
            RW_INTEL_DROPS
            RW_OBJ_SMELL(100)
            RW_BAD_CIVI
            RW_BOOBY_TRAPS

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Objective. Spawns a comms site at this module with a radio tower or radio players must destroy, guarded by sentries and patrols. Once it is destroyed every Reinforcements zone whose trigger radius reaches within the comms radius stops spotting and sends no more waves. Groups already hunting keep hunting. With Booby traps on it also lays a ring of traps just outside the cleared ground and counts how many detonate or are disarmed. Reports in the export whether it was destroyed, by whom and when, which zones it silenced, and the defenders' detections, losses and kills. A site destroyed in an earlier cycle spawns already destroyed and still silences its zones. Objectives can also be created from rw_import.txt with destroyComms instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_Photograph
    class RW_Core_Photograph: Module_F {
        scope = 2;
        displayName = "Photograph";
        category = "RW_Objectives";
        function = "RW_fnc_modulePhotograph";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(PhotographId,ID,"Names this objective in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_BOOL(Debug,Debug,"Log the setup and spawn and each photo and turn-in to the server RPT and draw its debug map markers. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingSite,Site)
            RW_A_STR(TargetClass,Target classname,"The object players must photograph. If the composition has more than one of this class mark the target with true as its fourth value.","""Land_Bulldozer_01_abandoned_F""")
            class Composition: Edit {
                property = RW_PROP(Composition);
                control = "EditMulti5";
                displayName = "Composition";
                tooltip = "Paste composition data: BIS_fnc_objectsGrabber output, or a list of [classname, [x, y, z], direction] entries with an optional fourth value true marking the target. Offsets are meters from the module with the site facing north; z is height above ground. The site turns with the module. Empty spawns only the target at the module.";
                typeName = "STRING";
                defaultValue = """""";
            };
            RW_A_NUM(ClearRadius,Clear radius,"Meters around the module where trees and bushes and rocks and walls are hidden when the site spawns. Buildings are kept. 0 clears nothing.",15)
            RW_A_BOOL(DisableSimulation,Freeze dressing,"Disable simulation on every composition object including the target. Saves performance. Frozen objects do not move or fall over.",true)

            RW_HEADING(HeadingPhoto,Photo)
            RW_A_NUM(MaxDistance,Photo distance,"Meters. The photo counts when taken with the SOG camera from this close or closer with part of the target in frame and in clear view.",150)
            RW_A_STR(FilmClass,Film classname,"Magazine given when the photo starts a new roll. A player already carrying a film roll gets the photo on that roll. Players hand it in at an Intel Turn-In to complete the objective. Film dropped on the ground no longer counts.","""rw_inv_film_roll""")

            RW_HEADING(HeadingSpawn,Spawning)
            class SpawnMode: Combo {
                property = RW_PROP(SpawnMode);
                displayName = "Spawn mode";
                tooltip = "Trigger spawns the site when the trigger side comes near the module. Timer spawns it after the spawn delay.";
                typeName = "STRING";
                defaultValue = """trigger""";
                class Values {
                    class Trigger { name = "Trigger"; value = "trigger"; };
                    class Timer { name = "Timer"; value = "timer"; };
                };
            };
            RW_A_SIDE(TriggerSide,Trigger side,"The site spawns when this side enters the trigger. This side is also the enemy that the defenders detect and whose kills they count.","""west""")
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters. Keep it beyond view of the site so players do not see it appear.",800)
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Players higher than this do not count as on the ground. Aircraft use the air trigger radius instead.",20)
            RW_A_AIR("Meters. A player of the trigger side in a flying helicopter or plane this close spawns it at any height. 0 leaves aircraft out.")
            RW_A_NUM(SpawnDelay,Spawn delay,"Seconds after mission start before a timer site spawns.",0)

            RW_OBJ_DEFENDERS_LISTS("""O_hssn_pavn65_squadleader_type56 O_hssn_pavn65_antitank_rpg2_sks O_hssn_pavn65_asstgunner_b40_type56 O_hssn_pavn65_squadleader_k50m O_hssn_pavn65_machinegunner_dp27 O_hssn_pavn65_asstgunner_dp27_sks O_hssn_pavn65_squadleader_sks O_hssn_pavn65_grenadier_sks O_hssn_pavn65_rifleman_sks O_hssn_pavn65_squadleader_type56 O_hssn_pavn65_ammobearer O_hssn_pavn65_rifleman_type56""","""O_hssn_pavn65_squadleader_type56 O_hssn_pavn65_antitank_rpg2_sks O_hssn_pavn65_asstgunner_b40_type56 O_hssn_pavn65_squadleader_k50m O_hssn_pavn65_machinegunner_dp27 O_hssn_pavn65_asstgunner_dp27_sks O_hssn_pavn65_squadleader_sks O_hssn_pavn65_grenadier_sks O_hssn_pavn65_rifleman_sks O_hssn_pavn65_squadleader_type56 O_hssn_pavn65_ammobearer O_hssn_pavn65_rifleman_type56""",0,0)
            RW_INTEL_DROPS
            RW_OBJ_SMELL(100)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Objective. Spawns a site at this module with a target object players must photograph with the SOG Prairie Fire camera, guarded by sentries and patrols. Players nearing it may smell it first. The first good photo goes on that player's film roll, a new roll when the player carries none; handing the roll in at an Intel Turn-In completes the objective, whoever carries it there. Reports in the export who took the photo and when, who turned it in and when, and the defenders' detections, losses and kills. A site completed in an earlier cycle spawns without defenders. Objectives can also be created from rw_import.txt with photograph instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_SoilSample
    class RW_Core_SoilSample: Module_F {
        scope = 2;
        displayName = "Soil Sample";
        category = "RW_Objectives";
        function = "RW_fnc_moduleSoilSample";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(SoilSampleId,ID,"Names this objective in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_BOOL(Debug,Debug,"Log the setup and each sample and turn-in to the server RPT and draw its debug map markers. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingSample,Sample)
            RW_A_NUM(Radius,Radius,"Meters around the module where players can collect a sample.",50)
            RW_A_NUM(SamplesRequired,Samples required,"Full cans that must be turned in at an Intel Turn-In to complete the objective. Extra cans count as ordinary intel.",1)
            RW_A_NUM(CollectDuration,Collect time,"Seconds the player spends filling a can.",10)
            RW_A_STR(EmptyClass,Empty can classname,"Magazine the player must carry to collect a sample. One is used up for each sample.","""rw_inv_tin_can_empty""")
            RW_A_STR(FullClass,Full can classname,"Magazine given for each sample. Players hand it in at an Intel Turn-In. A full can dropped on the ground no longer counts.","""rw_inv_tin_can_full""")

            RW_HEADING(HeadingPlayers,Players)
            RW_A_SIDE(TriggerSide,Trigger side,"The side that smells the site. Nothing spawns here so it decides nothing else.","""west""")
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Keeps aircraft from smelling the site.",20)

            RW_OBJ_SMELL_DEF(100,false)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Objective. An area around this module where players carrying an empty tin can collect soil through the ACE self-interaction menu. Each sample uses up one empty can and gives a full can; handing in enough full cans at an Intel Turn-In completes the objective whoever carries them there. Spawns no site or defenders. Smell hints are off unless turned on. Reports in the export the samples collected and turned in and who completed it and when. A site completed in an earlier cycle cannot be sampled again. Objectives can also be created from rw_import.txt with soilSample instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_SR71Recovery
    class RW_Core_SR71Recovery: Module_F {
        scope = 2;
        displayName = "SR71 Blackbox Recovery";
        category = "RW_Objectives";
        function = "RW_fnc_moduleSR71Recovery";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(SR71RecoveryId,ID,"Names this objective in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_BOOL(Debug,Debug,"Log the setup and spawn and the blackbox pickup and turn-in to the server RPT and draw its debug map markers. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingSite,Site)
            class Composition: Edit {
                property = RW_PROP(Composition);
                control = "EditMulti5";
                displayName = "Composition";
                tooltip = "Paste composition data: BIS_fnc_objectsGrabber output, or a list of [classname, [x, y, z], direction] entries. Offsets are meters from the module with the site facing north; z is height above ground. The site turns with the module. Empty spawns the built-in SR-71 wreck.";
                typeName = "STRING";
                defaultValue = """""";
            };
            RW_A_NUM(ClearRadius,Clear radius,"Meters around the module where trees and bushes and rocks and walls are hidden when the site spawns. Buildings are kept. 0 clears nothing.",30)
            RW_A_BOOL(DisableSimulation,Freeze wreck,"Disable simulation on every composition object. Saves performance. The blackbox always keeps its simulation.",true)
            RW_A_NUM(BoxMinDistance,Blackbox minimum distance,"Meters from the module. The blackbox lands in a random direction between the minimum and maximum distance.",25)
            RW_A_NUM(BoxMaxDistance,Blackbox maximum distance,"Meters from the module.",50)

            RW_HEADING(HeadingSpawn,Spawning)
            class SpawnMode: Combo {
                property = RW_PROP(SpawnMode);
                displayName = "Spawn mode";
                tooltip = "Timer spawns the site after the spawn delay. Trigger spawns it when the trigger side comes near the module.";
                typeName = "STRING";
                defaultValue = """timer""";
                class Values {
                    class Timer { name = "Timer"; value = "timer"; };
                    class Trigger { name = "Trigger"; value = "trigger"; };
                };
            };
            RW_A_SIDE(TriggerSide,Trigger side,"The site spawns when this side enters the trigger. This side is also the enemy that the defenders detect and whose kills they count.","""west""")
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters. Keep it beyond view of the site so players do not see it appear.",800)
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Players higher than this do not count as on the ground. Aircraft use the air trigger radius instead.",20)
            RW_A_AIR("Meters. A player of the trigger side in a flying helicopter or plane this close spawns it at any height. 0 leaves aircraft out.")
            RW_A_NUM(SpawnDelay,Spawn delay,"Seconds after mission start before a timer site spawns.",0)

            RW_OBJ_DEFENDERS_LISTS("""O_hssn_pavn65_squadleader_type56 O_hssn_pavn65_antitank_rpg2_sks O_hssn_pavn65_asstgunner_b40_type56 O_hssn_pavn65_squadleader_k50m O_hssn_pavn65_machinegunner_dp27 O_hssn_pavn65_asstgunner_dp27_sks O_hssn_pavn65_squadleader_sks O_hssn_pavn65_grenadier_sks O_hssn_pavn65_rifleman_sks O_hssn_pavn65_squadleader_type56 O_hssn_pavn65_ammobearer O_hssn_pavn65_rifleman_type56""","""O_hssn_pavn65_squadleader_type56 O_hssn_pavn65_antitank_rpg2_sks O_hssn_pavn65_asstgunner_b40_type56 O_hssn_pavn65_squadleader_k50m O_hssn_pavn65_machinegunner_dp27 O_hssn_pavn65_asstgunner_dp27_sks O_hssn_pavn65_squadleader_sks O_hssn_pavn65_grenadier_sks O_hssn_pavn65_rifleman_sks O_hssn_pavn65_squadleader_type56 O_hssn_pavn65_ammobearer O_hssn_pavn65_rifleman_type56""",200,0)
            RW_INTEL_DROPS
            RW_OBJ_SMELL(100)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Objective. Spawns a crashed SR-71 at this module with its MADAR blackbox thrown 25 to 50 meters from the wreck in a random direction. Sentries and patrols may guard it. Players nearing it may smell it first. Handing the blackbox in at an Intel Turn-In completes the objective whoever carries it there. Reports in the export whether the blackbox was found and who turned it in and when, and the defenders' detections, losses and kills. A site recovered in an earlier cycle spawns the wreck alone. Objectives can also be created from rw_import.txt with sr71 instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_Brightlight
    class RW_Core_Brightlight: Module_F {
        scope = 2;
        displayName = "Brightlight";
        category = "RW_Objectives";
        function = "RW_fnc_moduleBrightlight";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(BrightlightId,ID,"Names this objective in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_BOOL(Debug,Debug,"Log the setup and spawn and the pilot state changes to the server RPT and draw its debug map markers. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingCrash,Crash)
            class CrashType: Combo {
                property = RW_PROP(CrashType);
                displayName = "Crash type";
                tooltip = "The aircraft that went down. It decides the wreck, the pilot class and whether an ejector seat or an empty parachute falls. Helicopter crews do not bail out. The C-1A needs the Unsung mod for its wreck.";
                typeName = "STRING";
                defaultValue = """f4""";
                class Values {
                    class F100 { name = "F-100 Super Sabre"; value = "f100"; };
                    class F4 { name = "F-4 Phantom"; value = "f4"; };
                    class A1 { name = "A-1 Skyraider"; value = "a1"; };
                    class UH1 { name = "UH-1 Slick"; value = "uh1"; };
                    class UH1B { name = "UH-1 Slick (B)"; value = "uh1b"; };
                    class C1A { name = "C-1A Trader"; value = "c1a"; };
                };
            };
            class Composition: Edit {
                property = RW_PROP(Composition);
                control = "EditMulti5";
                displayName = "Composition";
                tooltip = "Paste composition data: BIS_fnc_objectsGrabber output, or a list of [classname, [x, y, z], direction] entries. Offsets are meters from the module with the site facing north; z is height above ground. The site turns with the module. Empty spawns the wreck of the crash type.";
                typeName = "STRING";
                defaultValue = """""";
            };
            RW_A_NUM(ClearRadius,Clear radius,"Meters around the module where trees and bushes and rocks and walls are hidden when the site spawns. Buildings are kept. 0 clears nothing.",30)
            RW_A_BOOL(DisableSimulation,Freeze wreck,"Disable simulation on every composition object. Saves performance.",true)
            RW_A_NUM(SeatMinDistance,Seat minimum distance,"Meters from the module. The ejector seat or empty parachute falls and lands in a random direction between the minimum and maximum distance.",100)
            RW_A_NUM(SeatMaxDistance,Seat maximum distance,"Meters from the module.",300)

            RW_HEADING(HeadingPilot,Pilot)
            RW_A_STR(PilotClass,Pilot classname,"Infantry class of the downed pilot. Empty uses the pilot of the crash type.","""vn_b_men_aircrew_05""")
            RW_A_STR(PilotName,Pilot name,"Name shown for the pilot in game. Empty keeps the unit name.","""""")
            RW_A_STR(PilotFace,Pilot face,"Face classname. Empty keeps the unit face.","""""")
            RW_A_STR(PilotSpeaker,Pilot voice,"Speaker classname. Empty keeps the unit voice.","""""")
            RW_A_SIDE(PilotSide,Pilot side,"Side of the pilot group. The defenders see him as an enemy when it is hostile to them.","""west""")
            RW_A_NUM(PilotMinDistance,Pilot minimum distance,"Meters from where the seat lands or from the module when there is no seat. The pilot is placed in a random direction between the minimum and maximum distance.",50)
            RW_A_NUM(PilotMaxDistance,Pilot maximum distance,"Meters.",100)
            RW_A_NUM(EvadeRadius,Evade radius,"Meters. The pilot crawls away from defender side AI that come this close until he is handcuffed. 0 turns it off.",50)
            RW_A_NUM(SmokeDelay,Smoke delay,"Minutes between the purple smokes the pilot throws. The first comes this long after he spawns and another each time it passes again. He only throws while free and still carrying his smoke. 0 turns it off.",30)

            RW_HEADING(HeadingSpawn,Spawning)
            class SpawnMode: Combo {
                property = RW_PROP(SpawnMode);
                displayName = "Spawn mode";
                tooltip = "Timer spawns the site after the spawn delay. Trigger spawns it when the trigger side comes near the module.";
                typeName = "STRING";
                defaultValue = """timer""";
                class Values {
                    class Timer { name = "Timer"; value = "timer"; };
                    class Trigger { name = "Trigger"; value = "trigger"; };
                };
            };
            RW_A_SIDE(TriggerSide,Trigger side,"The site spawns when this side enters the trigger. This side is also the enemy that the defenders detect and whose kills they count and the side credited for the rescue.","""west""")
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters. Keep it beyond view of the site so players do not see it appear.",800)
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Players higher than this do not count as on the ground. Aircraft use the air trigger radius instead.",20)
            RW_A_AIR("Meters. A player of the trigger side in a flying helicopter or plane this close spawns it at any height. 0 leaves aircraft out.")
            RW_A_NUM(SpawnDelay,Spawn delay,"Seconds after mission start before a timer site spawns.",0)

            RW_OBJ_DEFENDERS_OUTER("""O_hssn_nlf68_scout_mat49_localforce O_hssn_nlf68_scout_mat49_localforce O_hssn_nlf68_squadleader_ak_localforce O_hssn_nlf68_squadleader_mat49_localforce O_hssn_nlf68_rifleman_m1garand_localforce O_hssn_nlf68_rifleman_m1carbine_localforce O_hssn_nlf68_squadleader_mat49_localforce O_hssn_nlf68_rifleman_m1carbine_localforce O_hssn_nlf68_rifleman_k98k_localforce""",0,1)
            RW_INTEL_DROPS_DEF(10,"""O_hssn_nlf68_scout_mat49_localforce O_hssn_nlf68_scout_mat49_localforce O_hssn_nlf68_squadleader_ak_localforce O_hssn_nlf68_squadleader_mat49_localforce O_hssn_nlf68_rifleman_m1garand_localforce O_hssn_nlf68_rifleman_m1carbine_localforce O_hssn_nlf68_squadleader_mat49_localforce O_hssn_nlf68_rifleman_m1carbine_localforce O_hssn_nlf68_rifleman_k98k_localforce""")
            RW_OBJ_SMELL_DEF(100,false)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Objective. Spawns an aircraft crash site at this module. For jets an empty ejector seat falls under a parachute 100 to 300 meters away and the pilot lies 50 to 100 meters from where it lands; for the C-1A, which has no ejection seats, an empty parachute falls the same way; a helicopter pilot lies 50 to 100 meters from the wreck. The pilot has no headgear, facewear, backpack or weapons and one purple smoke, which he throws 30 minutes after he spawns and again every 30 minutes while still free. He never fights and crawls away from enemy AI that come near. The wreck burns with the vanilla fire and smoke modules, and the fire hurts the wreck and anyone standing in it. Sentries and a patrol may guard the wreck and an outer patrol walks 200 to 400 meters out. Smell hints are off unless turned on. Players handcuff the pilot with ACE and bring him alive to a Home Base. The objective is skipped when the mission has no Home Base. Reports in the export whether the pilot was rescued or killed, by whom and when, and the defenders' detections, losses and kills. A pilot rescued or killed in an earlier cycle does not return. Objectives can also be created from rw_import.txt with brightlight instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_GenericObjective
    class RW_Core_GenericObjective: Module_F {
        scope = 2;
        displayName = "Generic Objective";
        category = "RW_Objectives";
        function = "RW_fnc_moduleGenericObjective";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(GenericObjectiveId,ID,"Names this objective in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_BOOL(Debug,Debug,"Log the setup and spawn to the server RPT and draw its debug map markers. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingSite,Site)
            class Composition: Edit {
                property = RW_PROP(Composition);
                control = "EditMulti5";
                displayName = "Composition";
                tooltip = "Paste composition data: BIS_fnc_objectsGrabber output, or a list of [classname, [x, y, z], direction] entries. Offsets are meters from the module with the site facing north; z is height above ground. The site turns with the module. Empty spawns only the defenders.";
                typeName = "STRING";
                defaultValue = """""";
            };
            RW_A_NUM(ClearRadius,Clear radius,"Meters around the module where trees and bushes and rocks and walls are hidden when the site spawns. Buildings are kept. 0 clears nothing.",15)
            RW_A_BOOL(DisableSimulation,Freeze dressing,"Disable simulation on every composition object. Saves performance. Frozen objects do not move or fall over.",true)

            RW_HEADING(HeadingSpawn,Spawning)
            class SpawnMode: Combo {
                property = RW_PROP(SpawnMode);
                displayName = "Spawn mode";
                tooltip = "Trigger spawns the site when the trigger side comes near the module. Timer spawns it after the spawn delay.";
                typeName = "STRING";
                defaultValue = """trigger""";
                class Values {
                    class Trigger { name = "Trigger"; value = "trigger"; };
                    class Timer { name = "Timer"; value = "timer"; };
                };
            };
            RW_A_SIDE(TriggerSide,Trigger side,"The site spawns when this side enters the trigger. This side is also the enemy that the defenders detect and whose kills they count.","""west""")
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters. Keep it beyond view of the site so players do not see it appear.",800)
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Players higher than this do not count as on the ground. Aircraft use the air trigger radius instead.",20)
            RW_A_AIR("Meters. A player of the trigger side in a flying helicopter or plane this close spawns it at any height. 0 leaves aircraft out.")
            RW_A_NUM(SpawnDelay,Spawn delay,"Seconds after mission start before a timer site spawns.",0)

            RW_OBJ_DEFENDERS("""""")
            RW_INTEL_DROPS
            RW_OBJ_SMELL(100)
            RW_BOOBY_TRAPS

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Objective. Spawns a site at this module guarded by sentries and patrols, with nothing to complete. Players nearing it may smell it first. With Booby traps on it also lays a ring of traps just outside the cleared ground and counts how many detonate or are disarmed. Reports in the export the defenders' detections, losses and kills, and the backend decides what they mean. An empty composition spawns only the defenders. Objectives can also be created from rw_import.txt with generic instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_HVT
    class RW_Core_HVT: Module_F {
        scope = 2;
        displayName = "HVT";
        category = "RW_Objectives";
        function = "RW_fnc_moduleHVT";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(HVTId,ID,"Names this objective in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_BOOL(Debug,Debug,"Log the setup and spawn and the HVT state changes to the server RPT and draw its debug map markers. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingHVT,High Value Target)
            RW_A_STR(HvtClass,HVT classname,"The infantry unit players must capture. It stays where it spawns and never fights back.","""C_man_1""")
            RW_A_STR(HvtName,HVT name,"Name shown for the HVT in game. Empty keeps the unit name.","""""")
            RW_A_SIDE(HvtSide,HVT side,"Side of the HVT group.","""east""")
            RW_A_STR(HvtFace,HVT face,"Face classname. Empty keeps the unit face.","""""")
            RW_A_STR(HvtSpeaker,HVT voice,"Speaker classname. Empty keeps the unit voice.","""""")
            class HvtLoadout: Edit {
                property = RW_PROP(HvtLoadout);
                control = "EditMulti5";
                displayName = "HVT loadout";
                tooltip = "Paste a getUnitLoadout array or an ACE Arsenal export. Empty keeps the default gear of the unit.";
                typeName = "STRING";
                defaultValue = """""";
            };

            RW_HEADING(HeadingSite,Site)
            class Composition: Edit {
                property = RW_PROP(Composition);
                control = "EditMulti5";
                displayName = "Composition";
                tooltip = "Paste composition data: BIS_fnc_objectsGrabber output, or a list of [classname, [x, y, z], direction] entries. Offsets are meters from the module with the site facing north; z is height above ground. The site turns with the module. The HVT is placed in a building position of the composition, or beside the module when it has none. A punji toe-popper or tripwire classname in this list is planted only on a dry hole.";
                typeName = "STRING";
                defaultValue = """""";
            };
            RW_A_NUM(ClearRadius,Clear radius,"Meters around each site where trees and bushes and rocks and walls are hidden when the site spawns. Buildings are kept. 0 clears nothing.",15)
            RW_A_BOOL(DisableSimulation,Freeze dressing,"Disable simulation on every composition object. Saves performance. Frozen objects do not move or fall over.",true)

            RW_HEADING(HeadingDecoys,Decoys)
            RW_A_STR(DecoyGrids,Decoy grids,"8-digit grids of decoy sites. Each spawns the same composition and defenders without the HVT. Separate with commas or new lines.","""""")

            RW_HEADING(HeadingSpawn,Spawning)
            class SpawnMode: Combo {
                property = RW_PROP(SpawnMode);
                displayName = "Spawn mode";
                tooltip = "Trigger spawns each site when the trigger side comes near it. Timer spawns the sites after the spawn delay.";
                typeName = "STRING";
                defaultValue = """trigger""";
                class Values {
                    class Trigger { name = "Trigger"; value = "trigger"; };
                    class Timer { name = "Timer"; value = "timer"; };
                };
            };
            RW_A_SIDE(TriggerSide,Trigger side,"Each site spawns when this side enters its trigger. This side is also the enemy that the defenders detect and whose kills they count.","""west""")
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters. Keep it beyond view of the site so players do not see it appear.",800)
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Players higher than this do not count as on the ground. Aircraft use the air trigger radius instead.",20)
            RW_A_AIR("Meters. A player of the trigger side in a flying helicopter or plane this close spawns it at any height. 0 leaves aircraft out.")
            RW_A_NUM(SpawnDelay,Spawn delay,"Seconds after mission start before timer sites spawn.",0)

            RW_OBJ_DEFENDERS_LISTS("""O_hssn_nlf68_scout_mat49_localforce O_hssn_nlf68_scout_mat49_localforce""","""O_hssn_nlf68_scout_mat49_localforce O_hssn_nlf68_scout_mat49_localforce""",0,0)
            RW_A_BOOL(RovingSentry,Roving sentry,"One defender walks between the buildings around the site and pauses at each. The posted sentries and the circle patrol stay.",true)
            RW_INTEL_DROPS
            RW_OBJ_SMELL(100)
            RW_BAD_CIVI
            RW_BOOBY_TRAPS

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Objective. Spawns a site at this module holding a High Value Target guarded by sentries and patrols, plus optional decoy sites without the HVT. One defender can walk between the buildings. It can also hide bad civis at the real site and at every decoy. Players nearing any site may smell it first. With Booby traps on the real site and every decoy also lay a ring of traps just outside the cleared ground and the detonations and disarms count on this objective. A punji toe-popper or tripwire classname inside the composition is planted only on a dry hole and counts the same way. Players restrain the HVT with ACE and bring it alive and handcuffed to a Home Base. The objective is skipped when the mission has no Home Base. Reports in the export whether it was captured or killed, by whom and when, and the defenders' detections, losses and kills. An HVT captured or killed in an earlier cycle does not return. Objectives can also be created from rw_import.txt with hvt instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_POW
    class RW_Core_POW: Module_F {
        scope = 2;
        displayName = "POW";
        category = "RW_Objectives";
        function = "RW_fnc_modulePOW";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(POWId,ID,"Names this objective in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_BOOL(Debug,Debug,"Log the setup and spawn and the prisoner state changes to the server RPT and draw its debug map markers. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingPrisoners,Prisoners)
            class Prisoners: Edit {
                property = RW_PROP(Prisoners);
                control = "EditMulti5";
                displayName = "Prisoners";
                tooltip = "A list with one entry per prisoner. An entry is a classname such as ""C_man_1"", or a list of [key, value] pairs with class, name, face, speaker and loadout, for example [[""class"", ""C_man_1""], [""name"", ""Sgt Miller""]]. Required.";
                typeName = "STRING";
                defaultValue = """[""""C_man_1""""]""";
            };
            RW_A_SIDE(PrisonerSide,Prisoner side,"Side of the prisoner groups.","""civilian""")

            RW_HEADING(HeadingSite,Site)
            class Composition: Edit {
                property = RW_PROP(Composition);
                control = "EditMulti5";
                displayName = "Composition";
                tooltip = "Paste composition data: BIS_fnc_objectsGrabber output, or a list of [classname, [x, y, z], direction] entries. Offsets are meters from the module with the site facing north; z is height above ground. The site turns with the module. Prisoners are placed in building positions of the composition, or beside the module when it has too few. A punji toe-popper or tripwire classname in this list is planted only on a dry hole.";
                typeName = "STRING";
                defaultValue = """""";
            };
            RW_A_NUM(ClearRadius,Clear radius,"Meters around each site where trees and bushes and rocks and walls are hidden when the site spawns. Buildings are kept. 0 clears nothing.",15)
            RW_A_BOOL(DisableSimulation,Freeze dressing,"Disable simulation on every composition object. Saves performance. Frozen objects do not move or fall over.",true)

            RW_HEADING(HeadingDecoys,Decoys)
            RW_A_STR(DecoyGrids,Decoy grids,"8-digit grids of decoy sites. Each spawns the same composition and defenders without prisoners. Separate with commas or new lines.","""""")

            RW_HEADING(HeadingSpawn,Spawning)
            class SpawnMode: Combo {
                property = RW_PROP(SpawnMode);
                displayName = "Spawn mode";
                tooltip = "Trigger spawns each site when the trigger side comes near it. Timer spawns the sites after the spawn delay.";
                typeName = "STRING";
                defaultValue = """trigger""";
                class Values {
                    class Trigger { name = "Trigger"; value = "trigger"; };
                    class Timer { name = "Timer"; value = "timer"; };
                };
            };
            RW_A_SIDE(TriggerSide,Trigger side,"Each site spawns when this side enters its trigger. This side is also the enemy that the defenders detect and whose kills they count.","""west""")
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters. Keep it beyond view of the site so players do not see it appear.",800)
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Players higher than this do not count as on the ground. Aircraft use the air trigger radius instead.",20)
            RW_A_AIR("Meters. A player of the trigger side in a flying helicopter or plane this close spawns it at any height. 0 leaves aircraft out.")
            RW_A_NUM(SpawnDelay,Spawn delay,"Seconds after mission start before timer sites spawn.",0)

            RW_OBJ_DEFENDERS("""""")
            RW_A_BOOL(RovingSentry,Roving sentry,"One defender walks between the buildings around the site and pauses at each. The posted sentries and the circle patrol stay.",true)
            RW_INTEL_DROPS
            RW_OBJ_SMELL(100)
            RW_BAD_CIVI
            RW_BOOBY_TRAPS

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Objective. Spawns a site at this module holding one or more restrained prisoners guarded by sentries and patrols, plus optional decoy sites without prisoners. One defender can walk between the buildings. It can also hide bad civis at the real site and at every decoy. Players nearing any site may smell it first. With Booby traps on the real site and every decoy also lay a ring of traps just outside the cleared ground and the detonations and disarms count on this objective. A punji toe-popper or tripwire classname inside the composition is planted only on a dry hole and counts the same way. Players bring the prisoners alive and still handcuffed to a Home Base. The rescue completes once every surviving prisoner is there and fails if all of them die. The objective is skipped when the mission has no Home Base. Reports in the export each prisoner's state, who extracted or killed them, and the defenders' detections, losses and kills. Prisoners extracted or killed in an earlier cycle do not return. Objectives can also be created from rw_import.txt with pow instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_POOSite
    class RW_Core_POOSite: Module_F {
        scope = 2;
        displayName = "POO Site";
        category = "RW_Objectives";
        function = "RW_fnc_modulePOOSite";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(POOSiteId,ID,"Names this objective in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_BOOL(Debug,Debug,"Log the setup and spawn and the firing to the server RPT and draw its debug map markers. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingGun,Gun)
            RW_A_STR(TargetClass,Gun classname,"The artillery piece or mortar players must destroy. If the composition has more than one of this class mark the gun with true as its fourth value.","""vn_o_nva_static_mortar_type53""")
            RW_A_STR(CrewClass,Crew classnames,"Infantry classnames for the gun crew in seat order. One classname fills every seat. The crew is on the defender side. Empty uses the default crew of the gun. Separate with commas or new lines.","""O_hssn_nlf68_mortarcrew_tripod O_hssn_nlf68_mortarcrew_barrel O_hssn_nlf68_mortarcrew_ammo""")

            RW_HEADING(HeadingFire,Fire)
            RW_A_STR(TargetGrid,Target grid,"8-digit grid the gun fires at once it spawns. It must be within range of the gun. Required.","""""")
            RW_A_NUM(TargetSpread,Target spread,"Each salvo lands up to this many meters from the target grid.",50)
            RW_A_NUM(SalvoSize,Rounds per salvo,"",3)
            RW_A_NUM(SalvoInterval,Salvo interval,"Average seconds between salvos. Each wait varies by a quarter either way. Minimum 5.",60)
            RW_A_NUM(MaxRounds,Maximum rounds,"The gun stops after firing this many rounds. 0 fires until the gun or its gunner is killed.",0)

            RW_HEADING(HeadingSite,Site)
            class Composition: Edit {
                property = RW_PROP(Composition);
                control = "EditMulti5";
                displayName = "Composition";
                tooltip = "Paste composition data: BIS_fnc_objectsGrabber output, or a list of [classname, [x, y, z], direction] entries with an optional fourth value true marking the gun. Offsets are meters from the module with the site facing north; z is height above ground. The site turns with the module. Empty spawns only the gun at the module.";
                typeName = "STRING";
                defaultValue = """""";
            };
            RW_A_NUM(ClearRadius,Clear radius,"Meters around the module where trees and bushes and rocks and walls are hidden when the site spawns. Buildings are kept. 0 clears nothing.",20)
            RW_A_BOOL(DisableSimulation,Freeze dressing,"Disable simulation on every composition object except the gun. Saves performance. Frozen objects do not move or fall over.",true)

            RW_HEADING(HeadingSpawn,Spawning)
            class SpawnMode: Combo {
                property = RW_PROP(SpawnMode);
                displayName = "Spawn mode";
                tooltip = "Trigger spawns the site when the trigger side comes near the module and the gun starts firing. Timer spawns it after the spawn delay.";
                typeName = "STRING";
                defaultValue = """trigger""";
                class Values {
                    class Trigger { name = "Trigger"; value = "trigger"; };
                    class Timer { name = "Timer"; value = "timer"; };
                };
            };
            RW_A_SIDE(TriggerSide,Trigger side,"The site spawns when this side enters the trigger. This side is also the enemy that the defenders detect and whose kills they count.","""west""")
            RW_A_NUM(TriggerRadius,Trigger radius,"Meters. Keep it beyond view of the site so players hear the gun before they see it.",800)
            RW_A_NUM(TriggerHeight,Trigger height,"Meters. Players higher than this do not count as on the ground. Aircraft use the air trigger radius instead.",20)
            RW_A_AIR("Meters. A player of the trigger side in a flying helicopter or plane this close spawns it at any height. 0 leaves aircraft out.")
            RW_A_NUM(SpawnDelay,Spawn delay,"Seconds after mission start before a timer site spawns.",0)

            RW_OBJ_DEFENDERS_LISTS("""vn_o_men_nva_34 vn_o_men_nva_35""","""O_hssn_nlf68_squadleader_ak_localforce O_hssn_nlf68_squadleader_mat49_localforce O_hssn_nlf68_rifleman_m1garand_localforce O_hssn_nlf68_rifleman_m1carbine_localforce O_hssn_nlf68_squadleader_mat49_localforce O_hssn_nlf68_rifleman_m1carbine_localforce O_hssn_nlf68_rifleman_k98k_localforce""",0,0)
            RW_INTEL_DROPS

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Objective. Spawns a crewed artillery piece or mortar at this module that fires at a target grid, guarded by sentries and patrols. Players track the gun down and destroy it; killing the crew silences it but does not complete the objective. Reports in the export whether it was destroyed, by whom and when, the rounds fired, the surviving crew, and the defenders' detections, losses and kills. A gun destroyed in an earlier cycle spawns already destroyed without crew or defenders. Objectives can also be created from rw_import.txt with poo instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_MobileMortar
    class RW_Core_MobileMortar: Module_F {
        scope = 2;
        displayName = "Mobile Mortar Crews";
        category = "RW_Objectives";
        function = "RW_fnc_moduleMobileMortar";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(MobileMortarId,ID,"Names this objective in the export results. Leave empty to use the 8-digit grid of the module.","""""")
            RW_A_BOOL(Debug,Debug,"Log the setup and the firing to the server RPT and draw its debug map markers. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingCrew,Crew)
            RW_A_SIDE(CrewSide,Crew side,"Side the crew fights for.","""east""")
            RW_A_STR(CrewClassnames,Crew classnames,"Infantry classnames for the three crewmen. One classname is used three times. Extra classnames are ignored. Separate with spaces or new lines.","""O_hssn_nlf68_mortarcrew_tripod O_hssn_nlf68_mortarcrew_barrel O_hssn_nlf68_mortarcrew_ammo""")
            RW_A_STR(MortarClass,Mortar classname,"Static weapon spawned at each firing position.","""vn_o_nva_static_mortar_type53""")

            RW_HEADING(HeadingFire,Fire)
            RW_A_STR(TargetGrid,Target grid,"8-digit grid the mortar fires at. The firing positions must be able to reach it. Required.","""""")
            RW_A_NUM(TargetSpread,Target spread,"Each salvo lands up to this many meters from the target grid.",50)
            RW_A_NUM(SalvoSize,Rounds per salvo,"Rounds fired each time the crew sets up. Minimum 1.",3)
            RW_A_NUM(SetupTime,Setup time,"Seconds the crew waits after the mortar is placed before it fires.",30)
            RW_A_NUM(PackTime,Pack time,"Seconds the crew waits after firing before the mortar is removed.",30)

            RW_HEADING(HeadingMove,Movement)
            RW_A_NUM(MoveMin,Minimum move,"Meters. Closest a firing position may be to the module. Minimum 50.",200)
            RW_A_NUM(MoveMax,Maximum move,"Meters. Farthest a firing position may be from the module.",800)
            RW_A_NUM(HopMin,Minimum hop,"Meters. The next position is at least this far from the last one.",150)
            RW_A_NUM(ResumeTime,Resume time,"Seconds the crew keeps fighting before it moves again. The wait restarts while an enemy is still close.",120)
            RW_A_NUM(EngageRadius,Engage radius,"Meters. An enemy within this distance that the crew knows about stops the fire mission. Minimum 25.",150)

            RW_HEADING(HeadingSpawn,Spawning)
            RW_A_NUM(SpawnDelay,Spawn delay,"Seconds after mission start before the crew spawns.",0)
            RW_A_SIDE(TriggerSide,Enemy side,"The enemy the crew detects and whose kills it counts.","""west""")

            RW_HEADING(HeadingDetection,Detection)
            RW_A_NUM(DetectionThreshold,Detection threshold,"The crew counts as having seen an enemy once it knows about one this well. The scale is 0 to 4.",1.5)
            RW_A_BOOL(DetectAI,Detect AI,"Off detects only players of the enemy side. On also detects their AI units.",false)

            RW_INTEL_DROPS

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Objective. Spawns a three-man crew at mission start that walks between firing positions around this module, sets up a mortar, fires a salvo at a target grid, packs the mortar and moves again. Under fire or when they see an enemy close they leave the mortar and fight, then resume after the resume time if at least two crewmen are alive. The objective is complete when the whole crew is dead. It does not spawn sentries or patrols. Reports rounds fired, salvos, the last firing grid, and the crew detections, losses and kills. A crew eliminated in an earlier cycle is not spawned again. Objectives can also be created from rw_import.txt with mobileMortar instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_AICrew
    class RW_Core_AICrew: Module_F {
        scope = 2;
        displayName = "AI Crew";
        category = "RW_QOL";
        function = "RW_fnc_moduleAICrew";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(AICrewId,ID,"Names this module. Leave empty to use the 8-digit grid of the module. The name must be unique across every RW system.","""""")
            RW_A_BOOL(Debug,Debug,"Log crew changes to the server RPT and mark the vehicles on the debug map. Admins show the markers with the rwdebug chat command or the ACE menu.",false)

            RW_HEADING(HeadingCrew,Crew)
            class CrewSide: Combo {
                property = RW_PROP(CrewSide);
                displayName = "Crew side";
                tooltip = "Same as driver uses the side of the player who requests the crew.";
                typeName = "STRING";
                defaultValue = """driver""";
                class Values {
                    class Driver { name = "Same as driver"; value = "driver"; };
                    class East { name = "OPFOR"; value = "east"; };
                    class West { name = "BLUFOR"; value = "west"; };
                    class Independent { name = "Independent"; value = "independent"; };
                    class Civilian { name = "Civilian"; value = "civilian"; };
                };
            };
            class GunnerClassnames: Edit {
                property = RW_PROP(GunnerClassnames);
                control = "EditMulti5";
                displayName = "Gunner classnames";
                tooltip = "Infantry classnames. One is picked at random for each gun. Empty skips this module. Separate with commas or new lines.";
                typeName = "STRING";
                defaultValue = """vn_b_men_usmc_recon_70_01 vn_b_men_usmc_recon_70_02 vn_b_men_usmc_recon_70_03 vn_b_men_usmc_recon_70_09 vn_b_men_usmc_recon_70_05 vn_b_men_usmc_recon_70_04 vn_b_men_usmc_recon_70_06 vn_b_men_usmc_recon_70_07""";
            };
            RW_A_NUM(MaxCrew,Maximum crew,"0 fills every free gun. Seats with no weapon are skipped so a copilot seat stays empty.",0)

            RW_HEADING(HeadingSkills,Skills)
            RW_A_NUM(AimingAccuracy,Aiming accuracy,"0 is poor and 1 is perfect.",0.8)
            RW_A_NUM(AimingShake,Aiming shake,"0 is unsteady and 1 is steady.",0.6)
            RW_A_NUM(AimingSpeed,Aiming speed,"0 is slow and 1 is instant.",0.9)
            RW_A_NUM(SpotDistance,Spot distance,"0 is short and 1 is far.",0.8)
            RW_A_NUM(SpotTime,Spot time,"0 is slow and 1 is instant.",0.8)
            RW_A_NUM(Courage,Courage,"0 is timid and 1 is fearless.",1)

            RW_HEADING(HeadingBehavior,Behavior)
            RW_A_NUM(DeletionDistance,Deletion distance,"A gunner who leaves the vehicle and moves farther than this is deleted. 0 keeps them.",30)
            RW_A_NUM(MonitorInterval,Monitor interval,"Seconds between checks. Also how often the crew is moved onto the machine that owns the vehicle. Minimum 1.",5)
            RW_A_BOOL(LockPositions,Lock crew seats,"Locks the seats the crew took so a player cannot take those guns. Cargo seats stay open.",true)

            RW_HEADING(HeadingConditions,Conditions)
            RW_A_BOOL(RequireEngineOff,Require engine off,"The engine must be off.",true)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Sync the boats whose drivers may request AI gunners from the ACE self-interaction menu. A floating boat can request crew. The engine must be off unless that check is turned off. Crew fill armed turrets only, including door guns, and they cannot be damaged. Cargo seats stay open. The crew is moved onto the machine that owns the boat so the guns aim and fire. Gunners who leave the boat and walk too far are deleted. Boats can also be named from rw_import.txt with aiCrew instructions.";
        };
    };
#undef RW_MODULE

#define RW_MODULE RW_Core_BadCivi
    class RW_Core_BadCivi: Module_F {
        scope = 2;
        displayName = "Bad Civi";
        category = "RW_Systems";
        function = "RW_fnc_moduleBadCivi";
        functionPriority = 2;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            RW_HEADING(HeadingGeneral,General)
            RW_A_STR(BadCiviId,ID,"Names this module. Leave empty to use the 8-digit grid of the module. The name must be unique across every RW system.","""""")
            RW_A_BOOL(Debug,Debug,"Log each disguise and each draw to the server RPT.",false)

            RW_HEADING(HeadingSides,Sides)
            RW_A_SIDE(TriggerSide,Trigger side,"Side that makes him draw when it comes close.","""west""")
            RW_A_SIDE(UnitSide,Unit side,"Side he fights for. A civilian-looking man on this side will shoot the trigger side.","""east""")
            RW_A_NUM(DetectionDistance,Detection distance,"Meters. He may draw once this side is this close. Minimum 1.",5)
            RW_A_NUM(Chance,Chance,"Percent chance from 0 to 100 that he draws when the trigger side comes close. A miss is tried again the next time they leave and come back.",50)

            RW_HEADING(HeadingWeapon,Weapon)
            RW_A_STR(Weapon,Weapon,"Classname of the weapon he draws.","""hgun_Pistol_01_F""")
            RW_A_STR(Magazine,Magazine,"Classname of the magazine for that weapon.","""10Rnd_9x21_Mag""")
            RW_A_NUM(MagazineCount,Magazine count,"How many magazines he is given. 0 gives the weapon with none.",1)

            RW_HEADING(HeadingBehavior,Behavior)
            RW_A_BOOL(DisableMovement,Disable movement,"He cannot walk until he draws.",true)
            RW_A_BOOL(ForceStanding,Force standing,"He stands upright until he draws.",true)

            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Sync the men who should look unarmed until the trigger side walks up to them. Each one is moved onto the unit side and may draw a pistol when that side comes close. A failed chance is tried again the next time the side leaves and comes back. Men can also be named from rw_import.txt with badCivi instructions. POW, HVT, Destroy and Camp can spawn their own.";
        };
    };
#undef RW_MODULE
};

class RW_Notebook {
    idd = 48250;
    movingEnable = 0;
    enableSimulation = 1;

    onLoad = "uiNamespace setVariable ['RW_Notebook_Display', _this select 0];";
    onUnload = "uiNamespace setVariable ['RW_Notebook_Display', displayNull]; RW_notebook_OPEN = false;";

    class ControlsBackground {};
    class Controls {};
};
