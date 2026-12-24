from "%globalsDarg/darg_library.nut" import *
from "%darg/helpers/bitmap.nut" import mkBitmapPictureLazy
from "%rGui/components/currencyComp.nut" import mkCurrencyComp
from "%rGui/components/currencyStyles.nut" import CS_SMALL
from "%rGui/components/selectedLine.nut" import selectedLineHorSolid, opacityTransition
from "%rGui/style/gradients.nut" import gradTexSize, mkGradientCtorRadial
from "%rGui/unitMods/modsComps.nut" import mkLevelLock, mkNotPurchasedShade, mkModImage, mkEquippedFrame,
  mkUnseenModIndicator
from "%rGui/unitMods/unitModsConst.nut" import modH, modW, modsGap, activeColor, modContentMargin
from "%rGui/unitMods/unitModsScroll.nut" import startCarouselAnimScroll, carouselScrollHandler, getCarouselPosX
from "%rGui/unitMods/unitModsState.nut" import unit, unitMods, curModId, mkCurUnitModCostComp, iconCfg, isOwn,
  slotModKey
from "%rGui/unitMods/unseenMods.nut" import unseenCampUnitMods, markUnitModsSeen


const bgColor = 0x990C1113
let contentMargin = [hdpx(10), hdpx(15)]

let bgGradient = mkBitmapPictureLazy(gradTexSize, gradTexSize / 4,
  mkGradientCtorRadial(activeColor, 0, gradTexSize / 8, gradTexSize / 2.5, gradTexSize / 2, gradTexSize / 4))

function mkModContent(content, isActive, isHover) {
  let bgImg = bgGradient()
  return {
    size = [SIZE_TO_CONTENT, modH]

    children = [
      @() {
        size = FLEX
        rendObj = ROBJ_SOLID
        color = bgColor
        transitions = opacityTransition
      }
      @() {
        watch = [isActive, isHover]
        size = FLEX
        rendObj = ROBJ_IMAGE
        image = bgImg
        opacity = isActive.get() ? 1
          : isHover.get() ? 0.5
          : 0
        transitions = opacityTransition
      }
    ].append(content)
  }
}

let mkIcon = @(icon, size) {
  size = FLEX
  rendObj = ROBJ_IMAGE
  keepAspect = KEEP_ASPECT_FIT
  image = Picture($"ui/gameuiskin#{icon}:{size[0]}:{size[1]}:P")
}

let mkEquippedIcon = @(isEquipped) @() !isEquipped.get() ? { watch = isEquipped }
  : {
      watch = [iconCfg, isEquipped]
      pos = [0, iconCfg.get().size[1] / 2]
      hplace = ALIGN_CENTER
      vplace = ALIGN_BOTTOM
      size = iconCfg.get().size
      children = [
        mkIcon(iconCfg.get().imgOutline, iconCfg.get().size)
        mkIcon(iconCfg.get().img, iconCfg.get().size).__update({ color = 0xFF000000 })
      ]
    }

function mkModContentData(mod, idx) {
  let stateFlags = Watched(0)
  let id = mod?.name
  let locId = $"modification/{id}"
  let reqLevel = mod?.reqLevel ?? 0
  let cost = mkCurUnitModCostComp(mod)
  let isDisplayedAsPurchased = Computed(@() unit.get()?.isPremium || unit.get()?.isUpgraded)
  let isPurchased = Computed(@() isDisplayedAsPurchased.get() || unitMods.get()?[id] != null)
  let isLocked = Computed(@() !isPurchased.get() && reqLevel > (unit.get()?.level ?? 0) && !isDisplayedAsPurchased.get())
  let hasModNotOwn = Computed(@() !isLocked.get() && !isOwn.get() && cost.get().price == 0)
  let isEquipped = Computed(@() unitMods.get()?[id])
  let isActive = Computed(@() curModId.get() == id || (stateFlags.get() & S_ACTIVE) != 0)
  let textSize = calc_str_box(loc(locId), fontVeryTinyAccentedShaded)[0]

  return {
    id
    stateFlags
    content = {
      key = slotModKey(idx)
      size = [modW, modH]
      halign = ALIGN_CENTER
      valign = ALIGN_CENTER
      children = [
        mkModImage(mod)
        {
          maxWidth = textSize + contentMargin[1] * 2 > modW ? modW - contentMargin[1] * 2 : null
          vplace = ALIGN_TOP
          hplace = ALIGN_RIGHT
          margin = contentMargin
          rendObj = ROBJ_TEXT
          text = loc(locId)
          behavior = Behaviors.Marquee
          delay = defMarqueeDelay
          speed = hdpx(50)
        }.__update(fontVeryTinyAccentedShaded)

        mkNotPurchasedShade(Computed(@() isPurchased.get() || hasModNotOwn.get()))
        mkEquippedFrame(isEquipped, isActive)
        mkEquippedIcon(isEquipped)
        @() {
          watch = isLocked
          hplace = ALIGN_RIGHT
          vplace = ALIGN_BOTTOM
          padding = hdpx(10)
          children = isLocked.get() ? mkLevelLock(reqLevel) : null
        }
        @() {
          watch = [isPurchased, isLocked, hasModNotOwn, cost]
          margin = modContentMargin
          vplace = ALIGN_BOTTOM
          hplace = ALIGN_RIGHT
          children = isPurchased.get() || isLocked.get() || hasModNotOwn.get() ? null
            : mkCurrencyComp(cost.get().price, cost.get().currencyId, CS_SMALL)
        }
        mkUnseenModIndicator(Computed(@() id in unseenCampUnitMods.get()?[unit.get()?.name]))
      ]
    }
  }
}

function mkMod(id, content, stateFlags, idx) {
  let isActive = Computed(@() curModId.get() == id || (stateFlags.get() & S_ACTIVE) != 0)
  let isHover = Computed(@() stateFlags.get() & S_HOVER)

  return {
    key = isActive
    size = FLEX_V
    behavior = Behaviors.Button
    onElemState = @(v) stateFlags.set(v)
    clickableInfo = loc("mainmenu/btnSelect")
    function onClick() {
      markUnitModsSeen(unit.get()?.name, [id])
      curModId.set(id)
      startCarouselAnimScroll(getCarouselPosX(idx))
    }
    onAttach = @() isActive.get() ? carouselScrollHandler.scrollToX(getCarouselPosX(idx)) : null
    sound = { click = "choose" }
    flow = FLOW_VERTICAL
    children = [
      selectedLineHorSolid(isActive)
      mkModContent(content, isActive, isHover)
    ]
  }
}

let mkMods = @(modsSorted) {
  size = FLEX_V
  flow = FLOW_HORIZONTAL
  gap = modsGap
  children = modsSorted
    .map(function(mod, idx) {
       let { id, content, stateFlags } = mkModContentData(mod, idx)
       return mkMod(id, content, stateFlags, idx)
    })
}

return {
  mkMods

  contentMargin
  bgColor
  bgGradient

  mkEquippedIcon
}
