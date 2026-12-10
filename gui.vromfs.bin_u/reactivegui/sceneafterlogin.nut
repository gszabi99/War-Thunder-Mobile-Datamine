from "%globalsDarg/darg_library.nut" import *
from "%darg/helpers/compToCompAnim.nut" import compToCompAnimations
from "%appGlobals/clientState/clientState.nut" import isInBattle, isInMpSession, isInFlightMenu, isMpStatisticsActive
from "%appGlobals/clientState/initialState.nut" import shouldDisableMenu
from "%appGlobals/clientState/respawnStateBase.nut" import isInRespawn
from "%appGlobals/pServer/bqClient.nut" import sendNewbieBqEvent
from "%rGui/behindScene.nut" import behindScene
from "%rGui/components/modalWindows.nut" import modalWindowsComponent
import "%rGui/flightMenu/flightMenu.nut" as flightMenu
import "%rGui/hud/hudArtilleryMap.nut" as hudArtilleryMap
import "%rGui/hud/hudBase.nut" as hudBase
import "%rGui/hud/hudSpectator.nut" as hudSpectator
from "%rGui/hud/tacticalMap/hudTacticalMapScene.nut" import isTacticalMapSceneOpened, tacticalMapScene
from "%rGui/hud/voiceMsg/hudVoiceMsgMapScene.nut" import isVoiceMsgMapSceneOpened, voiceMsgMapScene
from "%rGui/hudState.nut" import isInSpectatorMode, isInArtilleryMap
import "%rGui/mainMenu/mainMenuWnd.nut" as mainMenuWnd
import "%rGui/mpStatistics/mpStatisticsWnd.nut" as mpStatisticsWnd
from "%rGui/navState.nut" import scenesOrder, getTopScene
import "%rGui/respawn/respawnWnd.nut" as respawnWnd


require("%rGui/debriefing/debriefingWnd.nut")
require("%rGui/attributes/unitAttr/unitAttrWnd.nut")
require("%rGui/attributes/slotAttr/slotAttrWnd.nut")
require("%rGui/attributes/slotAttr/slotExpWnd.nut")
require("%rGui/attributes/slotAttr/resetSlotLevelWnd.nut")
require("%rGui/attributes/slotAttr/resetSlotSelectionMsg.nut")
require("%rGui/unitDetails/unitDetailsWnd.nut")
require("%rGui/unitMods/unitModsWnd.nut")
require("%rGui/unitMods/unitModsSlotsWnd.nut")
require("%rGui/unitsTree/unitsTreeWnd.nut")
require("%rGui/unitCustom/unitCustomWnd.nut")
require("%rGui/slotBar/selectUnitToSlotWnd.nut")
require("%rGui/slotBar/slotPresetsWnd.nut")
require("%rGui/quests/questsWnd.nut")
require("%rGui/quests/questRewardsWnd.nut")
require("%rGui/shop/shopWnd.nut")
require("%rGui/queue/queueWnd.nut")
require("%rGui/queue/queuePenaltyWnd.nut")
require("%rGui/unit/debugUnits.nut")
require("%rGui/hudHints/hintsDebug.nut")
require("%rGui/loading/debugLoadingTips.nut")
require("%rGui/notifications/suggestMigrateAcc.nut")
require("%rGui/notifications/bqEvents.nut")
require("%rGui/notifications/benchmarkResult.nut")
require("%rGui/notifications/allowLimitedConnectionDownload.nut")
require("%rGui/notifications/allowGameAutoUpdate.nut")
require("%rGui/notifications/negativeBalanceWarning.nut")
require("%rGui/notifications/suggestUpdateMsg.nut")
require("%rGui/notifications/suggestLinkEmailMsgFacebook.nut")
require("%rGui/notifications/logEventsAfterLogin.nut")
require("%rGui/notifications/levelUpTelemetryEvent.nut")
require("%rGui/notifications/infoPopupWnd.nut")
require("%rGui/notifications/allowPushNotification.nut")
require("%rGui/account/notifyEmailRegistration.nut")
require("%rGui/account/emailLinkRewardState.nut")
require("%rGui/hudHints/shipObstacleWarning.nut")
require("%rGui/hudHints/shipDeathTimer.nut")
require("%rGui/hudHints/leaveZoneTimer.nut")
require("%rGui/hudHints/debuffWarnngs.nut")
require("%rGui/hudHints/killStreakHint.nut")
require("%rGui/hudHints/streakHint.nut")
require("%rGui/hudHints/pickUpItemMsg.nut")
require("%rGui/hudHints/fcRatingHint.nut")
require("%rGui/hudTuning/hudTuningWnd.nut")
require("%rGui/hudTuning/hudTuningBq.nut")
require("%rGui/hudTuning/hudTuningShareDebug.nut")
require("%rGui/tutorial/tutorialWnd/tutorialWnd.nut")
require("%rGui/tutorial/tutorialAfterFreeReward.nut")
require("%rGui/tutorial/tutorialUnitsResearch.nut")
require("%rGui/tutorial/tutorialArsenal.nut")
require("%rGui/tutorial/tutorialBattlePass.nut")
require("%rGui/tutorial/tutorialMainEvent.nut")
require("%rGui/tutorial/tutorialShop.nut")
require("%rGui/tutorial/choosingShellsTutorial.nut")
require("%rGui/tutorial/tutorialSlotAttributes.nut")
require("%rGui/tutorial/tutorialAttributes.nut")
require("%rGui/feedback/rateGameState.nut")
require("%rGui/updater/downloadAddonsWnd.nut")
require("%rGui/updater/downloadMsgCtor.nut")
require("%rGui/report/reportPlayerWnd.nut")
require("%rGui/weaponry/debugBullets.nut")
require("%rGui/unitCustom/unitDecals/debugDecals.nut")
require("%rGui/shop/unseenPurchaseMessage.nut")
require("%rGui/shop/checkPurchases.nut")
require("%rGui/shop/goodsPreview/goodsUnitPreviewWnd.nut")
require("%rGui/shop/goodsPreview/goodsSkinPreviewWnd.nut")
require("%rGui/shop/goodsPreview/goodsPremiumWnd.nut")
require("%rGui/shop/goodsPreview/subscriptionWnd.nut")
require("%rGui/shop/goodsPreview/goodsBpPointsPreviewWnd.nut")
require("%rGui/shop/goodsPreview/goodsCurrencyPreviewWnd.nut")
require("%rGui/shop/goodsPreview/goodsLootboxPreviewWnd.nut")
require("%rGui/shop/goodsPreview/goodsSlotsPreviewWnd.nut")
require("%rGui/shop/goodsPreview/goodsPreviewPuzzlePieceWnd.nut")
require("%rGui/shop/autoPreviewQueue.nut")
require("%rGui/shop/autoOpenLootboxes.nut")
require("%rGui/shop/lootboxOpenRouletteWnd.nut")
require("%rGui/shop/lootboxPreviewWnd.nut")
require("%rGui/shop/gifts.nut")
require("%rGui/news/newsWnd.nut")
require("%rGui/ads/debugAdsWnd.nut")
require("%rGui/ads/adsPreloaderWnd.nut")
require("%rGui/debugTools/pServerConsoleCmd.nut")
require("%rGui/debugTools/debugAbTests.nut")
require("%rGui/debugTools/debugGamepadIconsWnd.nut")
require("%rGui/debugTools/debugHudSpam.nut")
require("%rGui/debugTools/debugRewardPlateCompWnd.nut")
require("%rGui/debugTools/debugStreakWnd.nut")
require("%rGui/debugTools/debugFontsWnd.nut")
require("%rGui/debugTools/debugSkins/debugTuneSkinsWnd.nut")
require("%rGui/debugTools/debugMapPoints/mapEditorWnd.nut")
require("%rGui/gameModes/offlineBattlesWnd.nut")
require("%rGui/debugTools/debugLootboxWnd.nut")
require("%rGui/debugTools/localAutoTests.nut")
require("%rGui/unlocks/loginAwardWnd.nut")
require("%rGui/unlocks/achievementsHandler.nut")
require("%rGui/unlocks/userstatDebug.nut")
require("%rGui/unlocks/autoReceiveUnlockRewards.nut")
require("%rGui/unit/hangarUnitBattleData.nut")
require("%rGui/decorators/decoratorsScene.nut")
require("%rGui/battlePass/bpObsoletePurchaseWnd.nut")
require("%rGui/boosters/boostersPurchaseWnd.nut")
require("%rGui/notifications/consentFirebase/consentFirebaseWnd.nut")
require("%rGui/notifications/consentTcf/consentTcfWnd.nut")
require("%rGui/options/licenseWnd.nut")
require("%rGui/options/chooseMovementControls/chooseMovementControlsWnd.nut")
require("%rGui/contacts/contactsWnd.nut")
require("%rGui/contacts/myContactPresence.nut")
require("%rGui/squad/myExtData.nut")
require("%rGui/event/buyEventCurrenciesWnd.nut")
require("%rGui/event/profileUpdateOnSeasonEnd.nut")
require("%rGui/leaderboard/lbBestBattlesWnd.nut")
require("%rGui/debriefing/debrQuestsMgr.nut")
require("%rGui/debriefing/debrUnitWeapons.nut")
require("%rGui/loading/loadingScreen.nut")
  .setMissionLoadingScreen(require("%rGui/loading/missionLoadingScreen.nut"))
require("%rGui/chat/emojiInit.nut")
require("%rGui/chat/mpChatHandler.nut")
require("%rGui/consoleCmdAfterLogin.nut")
require("%rGui/hud/indicators/missionIndicatorsMgr.nut")
require("%rGui/unit/upgradeUnitWnd/unitUpgradeWnd.nut")
require("%rGui/dmViewer/protAnalysisOptionsWnd.nut")
require("%rGui/dmViewer/protAnalysisSimulationWnd.nut")
require("%rGui/dmViewer/modeXrayDebugExport.nut")
require("%rGui/syncCurrencies.nut")
require("%rGui/battlePass/battlePassPurchaseWnd.nut")
require("%rGui/battlePass/eventPassPurchaseWnd.nut")
require("%rGui/battlePass/passScene.nut")
require("%rGui/battlePass/operationPassPurchaseWnd.nut")
require("%rGui/battlePass/newPlayerBpWnd.nut")
require("%rGui/seasonScene/seasonScene.nut")
require("%rGui/seasonScene/seasonHelpWnd.nut")
require("%rGui/event/treeEvent/treeEventQuestsScene.nut")
require("%rGui/mainMenu/itemsBuyWnd.nut")
require("%rGui/clans/createClanWnd.nut")
require("%rGui/clans/searchClanWnd.nut")
require("%rGui/clans/clanInfoWnd.nut")
require("%rGui/clans/editClanWnd.nut")
require("%rGui/collections/collectionPuzzleWnd.nut")
require("%rGui/collections/convertDupesWnd.nut")
require("%rGui/clans/clanLeagueRewardsScene.nut")


isInBattle.subscribe(@(v)
  sendNewbieBqEvent(v ? "enterBattle" : "leaveBattle", { status = isInMpSession.get() ? "online" : "offline" }))

let battleScene = @() {
  watch = [isInRespawn, isInSpectatorMode, isInArtilleryMap, isInFlightMenu, isMpStatisticsActive,
    isVoiceMsgMapSceneOpened, isTacticalMapSceneOpened]
  key = {}
  size = FLEX
  children = isInFlightMenu.get() ? flightMenu
    : isMpStatisticsActive.get() ? mpStatisticsWnd
    : isInSpectatorMode.get() ? hudSpectator
    : isInRespawn.get() ? respawnWnd
    : isInArtilleryMap.get() ? hudArtilleryMap
    : isVoiceMsgMapSceneOpened.get() ? voiceMsgMapScene
    : isTacticalMapSceneOpened.get() ? tacticalMapScene
    : hudBase
}

return {
  size = FLEX
  children = [
    behindScene
    @() {
      watch = [scenesOrder, isInBattle]
      size = FLEX
      waitForChildrenFadeOut = true
      
      
      children = getTopScene(scenesOrder.get())
        ?? (isInBattle.get() ? battleScene
        : shouldDisableMenu ? null
        : mainMenuWnd)
    }
    modalWindowsComponent
    compToCompAnimations
  ]
}