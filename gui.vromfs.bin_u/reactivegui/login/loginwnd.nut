from "%globalsDarg/darg_library.nut" import *
from "console" import register_command
from "dagor.localize" import getCurrentLanguage
from "dagor.workcycle" import deferOnce, setInterval, clearTimer
from "eventbus" import eventbus_subscribe, eventbus_send
from "math" import round
from "%sqstd/platform.nut" import is_nswitch, is_ios
from "%sqstd/string.nut" import utf8ToUpper
from "%appGlobals/curCircuitOverride.nut" import getCurCircuitOverride, isExternalOperator
from "%appGlobals/loginState.nut" import LT_GAIJIN, LT_GOOGLE, LT_HUAWEI, LT_APPLE, LT_FIREBASE, LT_VKID, LT_GUEST,
  LT_FACEBOOK, LT_NSWITCH, SST_MAIL, SST_UNKNOWN, availableLoginTypes, isLoginByGajin
from "%rGui/components/buttonStyles.nut" import defButtonHeight, LOGIN_BTN
from "%rGui/components/textButton.nut" import mkCustomButton, textButtonPrimary, textButtonCommon, buttonsHGap
from "%rGui/components/textInput.nut" import textInput
from "%rGui/components/urlText.nut" import urlText, urlLikeButton
from "%rGui/controlsMenu/gpActBtn.nut" import btnBEscUp
from "%rGui/feedback/supportWnd.nut" import openSupportTicketWndOrUrl
from "%rGui/legal.nut" import legalByType, FORGOT_PASSWORD_URL, REGISTER_URL
import "%rGui/options/mkOption.nut" as mkOption
from "%rGui/options/options/langOptions.nut" import optLang
from "%rGui/options/optionsStyle.nut" import contentWidth
from "%rGui/style/stdAnimations.nut" import wndSwitchAnim, mkPressTransitionScale
from "%rGui/style/stdColors.nut" import textColor


let { GP_SUCCESS = 0, getGPStatus = @() 0 } = require("android.account.googleplay")

let fbButtonVisible = getCurrentLanguage() != "Russian"
let gpButtonVisible = getGPStatus() == GP_SUCCESS
let loginName = mkWatched(persist, "loginName", "")
let loginPas = mkWatched(persist, "loginPas", "")
let twoStepAuthCode = mkWatched(persist, "twoStepAuthCode", "")
let check2StepAuthCode = mkWatched(persist, "check2StepAuthCode", false)
let hasEmail2step = mkWatched(persist, "hasEmail2step", false)
let secStepType = mkWatched(persist, "secStepType", SST_UNKNOWN)
let isVkAllowed = mkWatched(persist, "isVkAllowed", getCurCircuitOverride("isVkLoginAllowed", false))

let showPasswordIconSize = [hdpxi(50), hdpxi(40)]

let isShowLanguagesList = Watched(false)
let isPasswordVisible = Watched(false)
let isCanViewPassword = Watched(true)

loginName.subscribe(function(_) {
  check2StepAuthCode.set(false)
  hasEmail2step.set(false)
})

loginPas.subscribe(function(v) {
  check2StepAuthCode.set(false)
  hasEmail2step.set(false)
  if (v == "")
    isCanViewPassword.set(true)
})

check2StepAuthCode.subscribe(@(v) v ? isLoginByGajin.set(true) : null)

eventbus_subscribe("updateAuthStates", function(params) {
  let incomingPass = params?.loginPas ?? loginPas.get()
  let isPassEqual = (loginPas.get() == incomingPass)
  loginName.set(params?.loginName ?? loginName.get())
  loginPas.set(incomingPass)
  isCanViewPassword.set(loginPas.get() == "" || (isCanViewPassword.get() && isPassEqual))
  check2StepAuthCode.set(params?.check2StepAuthCode ?? check2StepAuthCode.get())
  secStepType.set(params?.secStepType ?? SST_UNKNOWN)
  hasEmail2step.set(secStepType.get() == SST_MAIL)
})

let gaijinLogoWidth = round(256.0 / 128.0 * defButtonHeight).tointeger()
let appleLogoHeight = round(0.5 * defButtonHeight).tointeger()
let appleLogoWidth = round(48.0 / 58.0 * appleLogoHeight).tointeger()
let googleLogoHeight = round(0.5 * defButtonHeight).tointeger()
let googleLogoWidth = round(59.0 / 62.0 * googleLogoHeight).tointeger()
let vkLogoHeight = round(0.58 * defButtonHeight).tointeger()
let vkLogoWidth = round(0.96 * vkLogoHeight).tointeger()
let vkLogoGap = round(0.2 * defButtonHeight).tointeger()
const refrIconSize = hdpxi(37)
let cancelText = utf8ToUpper(loc("mainmenu/btnCancel"))

const urlColor = Color(0, 204, 255)
let loginButtonStyle = LOGIN_BTN
const loginButtonsHGap = hdpx(32)
const guestLoginButtonColor = 0xFF000000
const btnTxtColor = 0xFF000000

const resendTimeout = 30

local languageTitle = loc("profile/language")
let languageTitleEn = loc("profile/language/en")
languageTitle = languageTitle == languageTitleEn ? languageTitle
  : "".concat(languageTitle, loc("ui/parentheses/space", { text = languageTitleEn }))

function doLoginGaijin() {
  if (loginName.get() == "") {
    anim_start(loginName)
    return
  }

  if (loginPas.get() == "") {
    anim_start(loginPas)
    return
  }

  if (check2StepAuthCode.get() && twoStepAuthCode.get() == "") {
    anim_start(twoStepAuthCode)
    return
  }

  eventbus_send("doLogin", {
    loginType = LT_GAIJIN
    loginName = loginName.get()
    loginPas = loginPas.get()
    check2StepAuthCode = check2StepAuthCode.get()
    twoStepAuthCode = check2StepAuthCode.get() ? twoStepAuthCode.get() : ""
  })
}

let transparentButtonIconWidth = (0.5 * defButtonHeight).tointeger()
function transparentButton(text, icon, onClick, override = {}) {
  let stateFlags = Watched(0)
  return @() {
    behavior = Behaviors.Button
    watch = stateFlags
    size = [SIZE_TO_CONTENT, defButtonHeight]
    valign = ALIGN_CENTER
    flow = FLOW_HORIZONTAL
    gap = hdpx(30)
    onElemState = @(v) stateFlags.set(v)
    sound = const { click  = "click" }
    onClick
    children = [
      {
        rendObj = ROBJ_TEXT
        text
      }.__update(fontSmall, override?.textOverride ?? {})
      {
        rendObj = ROBJ_IMAGE
        size = transparentButtonIconWidth
        image = Picture($"{icon}:{transparentButtonIconWidth}:{transparentButtonIconWidth}")
      }
    ]
    ...mkPressTransitionScale(stateFlags.get())
  }
}

let languageButton = transparentButton(languageTitle, "ui/gameuiskin#menu_lang.svg",
  @() isShowLanguagesList.set(true))



let supportButton = transparentButton(loc("mainmenu/support"), "ui/gameuiskin#menu_support.svg",
  openSupportTicketWndOrUrl,
  {
    textOverride = {
      children = {
        rendObj = ROBJ_FRAME
        borderWidth = const [0, 0, 2, 0]
        size = FLEX
        pos = const [0, 2]
      }
    }
  })

let mkOperatorLogo = @(picPath) {
  size = [ gaijinLogoWidth, defButtonHeight ]
  rendObj = ROBJ_IMAGE
  image = Picture($"{picPath}:{gaijinLogoWidth}:{defButtonHeight}:P")
  keepAspect = KEEP_ASPECT_FIT
}

let mkTextInputField = @(textWatch, nameText, options = {}) textInput(textWatch, {
  placeholder = nameText
  onEscape = @() textWatch.set("")
}.__update(options))

let mkPasswordInputField = @() {
  watch = [isPasswordVisible, isCanViewPassword]
  valign = ALIGN_CENTER
  size = FLEX_H
  children = [
    mkTextInputField(loginPas, loc("mainmenu/password"), { password = isPasswordVisible.get() ? null : "\u2022" })
    isCanViewPassword.get()
      ? {
          rendObj = ROBJ_IMAGE
          size = showPasswordIconSize
          image = Picture($"ui/gameuiskin#icon_password_hide.svg:{showPasswordIconSize[0]}:{showPasswordIconSize[1]}:P")
          hplace = ALIGN_RIGHT
          pos = const [-hdpx(16), 0]
          behavior = Behaviors.Button
          onClick = @() isPasswordVisible.set(!isPasswordVisible.get())
          opacity = isPasswordVisible.get() ? 1.0 : 0.4
          keepAspect = true
        }
      : null
  ]
}

let sighUp = urlText(loc("mainmenu/signUp"), REGISTER_URL, { ovr = { hplace = ALIGN_RIGHT } }, !is_ios)
let recoveryPassword = urlText(loc("msgbox/btn_recovery"), FORGOT_PASSWORD_URL, {}, !is_ios)

let resendTimer = Watched(resendTimeout)
local timerMult = 1;
function updateResendTimer() {
  let v = resendTimer.get() - 1
  if ( v >= 0 )
    resendTimer.set(v)
}

check2StepAuthCode.subscribe( function (v) { if (v) resendTimer.set(resendTimeout * timerMult) } )

function doResendCode() {
  timerMult++
  eventbus_send("doLogin", {
    loginType = LT_GAIJIN
    loginName = loginName.get()
    loginPas = loginPas.get()
    check2StepAuthCode = false
    twoStepAuthCode = ""
  })
}
let resendCodeBlock = @() {
  size = const [FLEX, hdpx(55)]
  flow = FLOW_HORIZONTAL
  watch = resendTimer
  valign = ALIGN_CENTER
  children = resendTimer.get() > 0
    ? {
        rendObj = ROBJ_TEXT
        text = loc("msgbox/btn_resend_code_message", {value = resendTimer.get()})
        color = Color(192, 192, 192)
      }.__update(fontSmallShaded)
    : [
        urlLikeButton(loc("msgbox/btn_resend_code"), doResendCode, const { ovr = { hplace = ALIGN_RIGHT } })
        {
          size = refrIconSize
          rendObj = ROBJ_IMAGE
          image = Picture($"ui/gameuiskin#refresh.svg:{refrIconSize}:{refrIconSize}:P")
          keepAspect = KEEP_ASPECT_FIT
        }
      ]
}

let gaijinAuthorization = @() {
  watch = [check2StepAuthCode, hasEmail2step, secStepType]
  flow = FLOW_VERTICAL
  gap = hdpx(30)
  children = [
    {
      size = FLEX_H
      valign = ALIGN_CENTER
      children = [
        mkOperatorLogo(getCurCircuitOverride("operatorLogo", "!ui/gaijin_logo.svg"))
        sighUp
      ]
    }
    mkTextInputField(loginName, loc("mainmenu/login"), const { inputType = "mail" })
    mkPasswordInputField
    check2StepAuthCode.get()
      ? mkTextInputField(twoStepAuthCode, loc($"mainmenu/2step/code{secStepType.get()}"), const { inputType = "num" })
      : null
    hasEmail2step.get() ? resendCodeBlock : recoveryPassword
    {
      flow = FLOW_HORIZONTAL
      gap = buttonsHGap
      children = [
        textButtonCommon(cancelText, @() isLoginByGajin.set(false), { hotkeys = [btnBEscUp] })
        textButtonPrimary(utf8ToUpper(loc("msgbox/btn_signIn")), doLoginGaijin, { hotkeys = ["^J:X"] })
      ]
    }
  ]
}

let appleLoginButtonContent = {
  flow = FLOW_HORIZONTAL
  valign = ALIGN_CENTER
  gap = hdpx(15)
  children = [
    {
      size = [ appleLogoWidth, appleLogoHeight ]
      rendObj = ROBJ_IMAGE
      image = Picture($"ui/gameuiskin#apple_logo.svg:{appleLogoWidth}:{appleLogoHeight}")
      keepAspect = KEEP_ASPECT_FIT
      color = btnTxtColor
    }
    {
      rendObj = ROBJ_TEXT
      text = loc("mainmenu/AppleId")
      color = btnTxtColor
    }.__update(fontSmallAccented)
  ]
}

let nswitchLoginButtonContent = {
  flow = FLOW_HORIZONTAL
  valign = ALIGN_CENTER
  gap = hdpx(15)
  children = {
    rendObj = ROBJ_TEXT
    text = loc("mainmenu/nswitch")
    color = btnTxtColor
  }.__update(fontSmallAccented)
}

let googleLoginButtonContent = {
  flow = FLOW_HORIZONTAL
  valign = ALIGN_CENTER
  gap = hdpx(15)
  children = [
    {
      size = [ googleLogoWidth, googleLogoHeight ]
      rendObj = ROBJ_IMAGE
      image = Picture($"ui/gameuiskin#google_logo.svg:{googleLogoWidth}:{googleLogoHeight}")
      keepAspect = KEEP_ASPECT_FIT
      color = btnTxtColor
    }
    {
      rendObj = ROBJ_TEXT
      text = "Google"
      color = btnTxtColor
    }.__update(fontSmallAccented)
  ]
}

let huaweiLoginButtonContent = {
  flow = FLOW_HORIZONTAL
  valign = ALIGN_CENTER
  gap = hdpx(15)
  children = [
    {
      size = [ googleLogoWidth, googleLogoHeight ]
      rendObj = ROBJ_IMAGE
      image = Picture($"ui/gameuiskin#huawei_logo.svg:{googleLogoWidth}:{googleLogoHeight}")
      keepAspect = KEEP_ASPECT_FIT
      color = Color(203, 1, 33)
    }
    {
      rendObj = ROBJ_TEXT
      text = "Sign in with HUAWEI ID"
      color = btnTxtColor
    }.__update(fontSmallAccented)
  ]
}

let vkLoginButtonContent = {
  flow = FLOW_HORIZONTAL
  valign = ALIGN_CENTER
  gap = vkLogoGap
  children = [
    {
      size = [vkLogoWidth, vkLogoHeight]
      rendObj = ROBJ_IMAGE
      image = Picture($"ui/gameuiskin#icon_social_vk.svg:{vkLogoWidth}:{vkLogoHeight}")
      keepAspect = KEEP_ASPECT_FIT
      color = btnTxtColor
    }
    {
      rendObj = ROBJ_TEXT
      text = loc("mainmenu/vkid")
      color = btnTxtColor
    }.__update(fontSmallAccented)
  ]
}

let fbLoginButtonContent = {
  flow = FLOW_HORIZONTAL
  valign = ALIGN_CENTER
  gap = hdpx(15)
  children = [
    {
      size = [ googleLogoWidth, googleLogoHeight ]
      rendObj = ROBJ_IMAGE
      image = Picture($"ui/gameuiskin#facebook_logo.svg:{googleLogoWidth}:{googleLogoHeight}")
      keepAspect = KEEP_ASPECT_FIT
      color = btnTxtColor
    }
    {
      rendObj = ROBJ_TEXT
      text = "Facebook"
      color = btnTxtColor
    }.__update(fontSmallAccented)
  ]
}

let firebaseLoginButtonContent = freeze({
  flow = FLOW_HORIZONTAL
  valign = ALIGN_CENTER
  gap = hdpx(15)
  children = [
    {
      size = [ googleLogoWidth, googleLogoHeight ]
      rendObj = ROBJ_IMAGE
      image = Picture($"ui/gameuiskin#guest_login.svg:{googleLogoWidth}:{googleLogoHeight}")
      keepAspect = KEEP_ASPECT_FIT
      color = guestLoginButtonColor
    }
    {
      rendObj = ROBJ_TEXT
      text = loc("authorization_method/guest")
      color = guestLoginButtonColor
    }.__update(fontSmallAccented)
  ]
})

let guestLoginButtonContent = firebaseLoginButtonContent

let loginButtonCtors = {
  [LT_GAIJIN] = @() mkCustomButton(mkOperatorLogo(getCurCircuitOverride("operatorLogo", "!ui/gaijin_logo.svg")),
    @() isLoginByGajin.set(true),
    loginButtonStyle),
  [LT_GOOGLE] = !gpButtonVisible ? null : @() mkCustomButton(googleLoginButtonContent,
    @() eventbus_send("doLogin", { loginType = LT_GOOGLE }),
    loginButtonStyle),
  [LT_HUAWEI] = @() mkCustomButton(huaweiLoginButtonContent,
    @() eventbus_send("doLogin", { loginType = LT_HUAWEI }),
    loginButtonStyle),
  [LT_APPLE] = @() mkCustomButton(appleLoginButtonContent,
    @() eventbus_send("doLogin", { loginType = LT_APPLE }),
    loginButtonStyle),
  [LT_NSWITCH] = @() mkCustomButton(nswitchLoginButtonContent,
    @() eventbus_send("doLogin", { loginType = LT_NSWITCH }),
    loginButtonStyle),
  [LT_FIREBASE] = @() mkCustomButton(firebaseLoginButtonContent,
    @() eventbus_send("doLogin", { loginType = LT_FIREBASE }),
    loginButtonStyle),
  [LT_VKID] = function() {
    let vkButton = mkCustomButton(vkLoginButtonContent,
      @() eventbus_send("doLogin", { loginType = LT_VKID }),
      loginButtonStyle)
    return @() {
      watch = isVkAllowed
      children = !isVkAllowed.get() ? null
        : vkButton
    }
  },
  [LT_GUEST] = @() mkCustomButton(guestLoginButtonContent,
    @() eventbus_send("doLogin", { loginType = LT_GUEST }),
    loginButtonStyle),
  [LT_FACEBOOK] = !fbButtonVisible ? null : @() mkCustomButton(fbLoginButtonContent,
    @() eventbus_send("doLogin", { loginType = LT_FACEBOOK }),
    loginButtonStyle),
}.filter(@(btnCtor) btnCtor != null)

let mainAuthorizationButtons = {
  hplace = ALIGN_CENTER
  vplace = ALIGN_CENTER
  halign = ALIGN_CENTER
  flow = FLOW_VERTICAL
  gap = buttonsHGap
  children = [
    is_nswitch ? null : {
      rendObj = ROBJ_TEXT
      halign = ALIGN_CENTER
      text = loc("choose_authorization_method")
      color = textColor
    }.__update(fontMediumShaded)
    {
      gap = loginButtonsHGap
      hplace = ALIGN_CENTER
      vplace = ALIGN_CENTER
      halign = ALIGN_CENTER
      flow = FLOW_VERTICAL
      children = [LT_APPLE, LT_GOOGLE, LT_HUAWEI, LT_FIREBASE, LT_VKID, LT_GUEST, LT_FACEBOOK, LT_GAIJIN, LT_NSWITCH]
        .filter(@(lt) availableLoginTypes?[lt] ?? false)
        .map(@(lt) loginButtonCtors?[lt]())
    }
  ]
}

let langOptionsContent = {
  size = [contentWidth, FLEX]
  flow = FLOW_VERTICAL
  halign = ALIGN_LEFT
  valign = ALIGN_CENTER
  children = [
    mkOption(optLang)
    textButtonCommon(cancelText, @() isShowLanguagesList.set(false), { hotkeys = [btnBEscUp] })
  ]
}

let contentBlock = @() {
  watch = [ isLoginByGajin, isShowLanguagesList ]
  hplace = ALIGN_CENTER
  vplace = ALIGN_CENTER
  halign = ALIGN_CENTER
  children = isShowLanguagesList.get() ? langOptionsContent
    : isLoginByGajin.get() ? gaijinAuthorization
    : mainAuthorizationButtons
}

let supportBlock = {
  hplace = ALIGN_RIGHT
  halign = ALIGN_RIGHT
  flow = FLOW_VERTICAL
  children = [
    supportButton
    languageButton
  ]
}

let urlOvr = { ovr = { color = urlColor }, childOvr  = { color = urlColor } }
let termsOfServiceUrl = urlText(loc(legalByType.tos.locId), legalByType.tos.url, urlOvr)
let privacyPolicyUrl = urlText(loc(legalByType.pp.locId), legalByType.pp.url, urlOvr)
let checkAutoLogin = @() eventbus_send("login.checkAutoStart", {})

function mkMigAccUrl() {
  if (!isExternalOperator())
    return null
  let migrateAccURL = getCurCircuitOverride("migrateAccURL", "")
  if (migrateAccURL == "")
    return null
  let locKey = getCurrentLanguage() == "Russian" ? "migrateAccRu" : "migrateAccEn"
  let text = getCurCircuitOverride(locKey, "")
  let color = 0xFFFFFF00
  let attentionUrlOvr = { ovr = { color }, childOvr  = { color } }
  return urlText(text, migrateAccURL, attentionUrlOvr)
}

let bottomBlock = {
  hplace = ALIGN_CENTER
  vplace = ALIGN_BOTTOM
  halign = ALIGN_CENTER
  flow = FLOW_VERTICAL
  gap = hdpx(50)
  children = [
    mkMigAccUrl()
    {
      flow = FLOW_HORIZONTAL
      children = [
        termsOfServiceUrl
        {
          rendObj = ROBJ_TEXT
          text = loc("ui/comma")
        }.__update(fontSmall)
        privacyPolicyUrl
      ]
    }
  ]
}

let mkLoginWnd = @() {
  key = {}
  size = FLEX
  padding = saBordersRv
  rendObj = ROBJ_SOLID
  color = Color(17, 20, 26, 210)

  function onAttach() {
    eventbus_send("authState.request", {})
    deferOnce(checkAutoLogin)
    setInterval(1.0, updateResendTimer)
  }
  function onDetach() {
    clearTimer(updateResendTimer)
  }
  children = [
    contentBlock
    supportBlock
    bottomBlock
  ]
  animations = wndSwitchAnim
}

register_command(@() isVkAllowed.set(!isVkAllowed.get()), "login.toggleVkHide")

return mkLoginWnd
