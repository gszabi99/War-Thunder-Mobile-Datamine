from "%globalsDarg/darg_library.nut" import *
from "app" import get_cur_circuit_name
from "blkGetters" import get_local_custom_settings_blk
from "console" import register_command
from "dagor.clipboard" import set_clipboard_text
from "dagor.http" import httpRequest, HTTP_SUCCESS
from "dagor.iso8601" import parse_unix_time
from "dagor.system" import DBGLEVEL
from "dagor.time" import get_time_msec
from "dagor.workcycle" import setTimeout, clearTimer
from "eventbus" import eventbus_subscribe, eventbus_send
from "json" import parse_json
from "math" import ceil
import "utf8" as utf8
from "%sqstd/globalState.nut" import hardPersistWatched
from "%sqstd/platform.nut" import platformId
from "%globalScripts/dataBlockExt.nut" import setBlkValueByPath, getBlkValueByPath
from "%appGlobals/curCircuitOverride.nut" import getCurCircuitOverride
from "%appGlobals/loginState.nut" import isLoggedIn, isOnlineSettingsAvailable
from "%appGlobals/pServer/campaign.nut" import sharedStats
from "%rGui/language.nut" import wtmobLngId
from "%rGui/components/modalWindows.nut" import hasModalWindows
from "%rGui/components/msgBox.nut" import openMsgBox
from "%rGui/mainMenu/mainMenuState.nut" import isMainMenuAttached
from "types" import Integer, String


let logN = log_with_prefix("[NEWSFEED] ")

const newsFontId = "NEWS_FONT_ID"
const NEWSFEED_RECEIVED = "NewsFeedReceived"
const ARTICLE_RECEIVED = "NewsArticleReceived"
const SEEN_SAVE_ID = "news/lastSeenId"
const MSEC_BETWEEN_REQUESTS = 600000
const MIN_SESSIONS_TO_FORCE_SHOW = 5
const EMPTY_PAGE_ID = -1

let shortLang = wtmobLngId
let newsPlatform = platformId == "android" ? "android" : "ios"
let cfgId = get_cur_circuit_name().indexof("production") != null || get_cur_circuit_name().indexof("stable") != null
  ? "wtm_production" : "wtm_test"
let getFeedUrl = getCurCircuitOverride("getNewsFeedUrl",
    "https://newsfeed.gap.gaijin.net/api/patchnotes/{cfgId}/{shortLang}/?platform={newsPlatform}") 
  .subst({ shortLang, newsPlatform, cfgId })
let getArticleUrl = @(id) getCurCircuitOverride("getNewsArticleUrl",
    "https://newsfeed.gap.gaijin.net/api/patchnotes/{cfgId}/{shortLang}/{id}/?platform={newsPlatform}") 
  .subst({ id, shortLang, newsPlatform, cfgId })

let receivedArticles = hardPersistWatched("news.receivedArticles", {})
let newsfeed = hardPersistWatched("news.newsfeed", [])
let requestMadeTime = hardPersistWatched("news.requestMadeTime", 0)
let isNewsWndOpened = mkWatched(persist, "isOpened", false)
let isFeedReceived = Computed(@() newsfeed.get().len() > 0)
let receivedNewsFeedLang = persist("receivedNewsFeedLang", @() { value = null })
let playerSelectedArticleId = Watched(null)
let lastSeenId = Watched(-1)
let articlesPerPage = Watched(8)
let unreadArticles = hardPersistWatched("news.unreadArticles" {})
let curNewsStyleId = hardPersistWatched("news.curNewsStyleId", 1)

function saveCurNewsStyleId(id) {
  curNewsStyleId.set(id)
  let sBlk = get_local_custom_settings_blk()
  setBlkValueByPath(sBlk, newsFontId, id)
  eventbus_send("saveProfile", {})
}

let fontsCfg = [
  {
    name = $"{loc("options/fontSize")}: {loc("options/font/tiny")}"
    style = {
      font = fontTinyAccented
      h1Font = fontMedium
      h2Font = fontSmallAccented
      h3Font = fontSmall
    }
  },
  {
    name = $"{loc("options/fontSize")}: {loc("options/font/small")}"
    style = {
      font = fontSmall
      h1Font = fontBig
      h2Font = fontMedium
      h3Font = fontSmallAccented
    }
  },
  {
    name = $"{loc("options/fontSize")}: {loc("options/font/medium")}"
    style = {
      font = fontSmallAccented
      h1Font = fontLarge
      h2Font = fontBig
      h3Font = fontMedium
    }
  },
  {
    name = $"{loc("options/fontSize")}: {loc("options/font/big")}"
    style = {
      font = fontMedium
      h1Font = fontVeryLarge
      h2Font = fontLarge
      h3Font = fontBig
    }
  }
].map(@(v, i) v.__update({
  cb = @() saveCurNewsStyleId(i)
}))

let curNewsStyle = Computed(@() fontsCfg?[curNewsStyleId.get()].style ?? {})

let updateUnreadArticles = @() unreadArticles.mutate(function(v) {
  let lastId = lastSeenId.get()
  v.clear()
  foreach (_idx, info in newsfeed.get())
    if (info.id > lastId)
      v[info.id] <- true
})

if (receivedNewsFeedLang.value != shortLang) {
  receivedArticles.set({})
  newsfeed.set([])
  unreadArticles.set({})
  requestMadeTime.set(0)
}

let unseenArticleId = Computed(function() {
  if (lastSeenId.get() == -1)
    return null
  
  let lastId = lastSeenId.get()
  foreach (idx, info in newsfeed.get()) {
    if (idx >= articlesPerPage.get())
      break
    if (info.pinned > 0 && info.id > lastId)
      return info.id
  }
  
  local res = null
  foreach (idx, info in newsfeed.get()) {
    if (idx >= articlesPerPage.get())
      break
    if (info.id > lastId)
      res = info.id
  }
  return res
})

let curArticleId = Computed(function() {
  let id = playerSelectedArticleId.get()
  if (id != null && newsfeed.get().findvalue(@(v) v.id == id) != null)
    return id
  return unseenArticleId.get() ?? newsfeed.get()?[0].id
})
let curArticleContent = Computed(@() receivedArticles.get()?[curArticleId.get()])
let curArticleIdx = Computed(@() newsfeed.get().findindex(@(v) v.id == curArticleId.get()) ?? -1)
let haveUnseenArticles = Computed(@() unseenArticleId.get() != null)
let needShowNewsWnd = Computed(@() isMainMenuAttached.get()
  && haveUnseenArticles.get()
  && (sharedStats.get()?.sessionsCountPersist ?? 0) >= MIN_SESSIONS_TO_FORCE_SHOW
  && !hasModalWindows.get()
  && (curArticleContent.get()?.id ?? EMPTY_PAGE_ID) != EMPTY_PAGE_ID
)

let pagesCount = Computed(@() ceil(newsfeed.get().len() * 1.0 / articlesPerPage.get()))
let curPageIdx = Computed(@() curArticleIdx.get() / articlesPerPage.get())

function saveLastSeenId(id) {
  lastSeenId.set(id)
  let sBlk = get_local_custom_settings_blk()
  setBlkValueByPath(sBlk, SEEN_SAVE_ID, id)
  eventbus_send("saveProfile", {})
}

isNewsWndOpened.subscribe(function (v) {
  if (haveUnseenArticles.get())
    playerSelectedArticleId.set(null)

  if (v)
    updateUnreadArticles()
  else
    saveLastSeenId(newsfeed.get().reduce(@(res, val) max(res, val.id), lastSeenId.get()))
})

function loadNewsSettings() {
  let sBlk = get_local_custom_settings_blk()
  lastSeenId.set(getBlkValueByPath(sBlk, SEEN_SAVE_ID) ?? 0)
  curNewsStyleId.set(getBlkValueByPath(sBlk, newsFontId) ?? 1)
  updateUnreadArticles()
}
isOnlineSettingsAvailable.subscribe(@(v) v ? loadNewsSettings() : null)
if (isOnlineSettingsAvailable.get())
  loadNewsSettings()

function markArticleSeenById(id) {
  if (unreadArticles.get()?[id])
    unreadArticles.mutate(@(v) v.$rawdelete(id))
}

let markCurArticleSeen = @() markArticleSeenById(curArticleId.get())

let sortNewsfeed = @(a, b) b.pinned <=> a.pinned
  || b.iDate <=> a.iDate
  || b.id <=> a.id

function mkInfo(v) {
  let { id = null, date = null, title = "", thumb = null, pinned = 0, tags = [] } = v
  if (!(id instanceof Integer)) {
    logerr($"Bad newsfeed id type: {type(id)}  (id = {id})")
    return null
  }
  let iDate = date instanceof String ? (parse_unix_time(date) ?? -1) : -1
  local shortTitle = v?.titleshort ?? "undefined"
  if (shortTitle == "undefined" || utf8(shortTitle).charCount() > 50)
    shortTitle = null
  return { id, iDate, date, title, shortTitle, thumb, pinned, tags }
}

eventbus_subscribe(NEWSFEED_RECEIVED, function processNewsFeedList(response) {
  let { status = -1, http_code = -1, context = "", body = null } = response
  if (context != shortLang)
    return 

  if (status != HTTP_SUCCESS || http_code < 200 || 300 <= http_code || body == null) {
    logN($"Error getting feed response (http_code = {response?.http_code}, status = {status})")
    return
  }

  local result = null
  let bodyStr = body.as_string()
  if (bodyStr.startswith("<")) { 
    logN($"Request versions result is html page instead of data:\n{bodyStr}")
    return
  }
  try {
    result = parse_json(bodyStr).result
  }
  catch(e) {
    logN($"Error parsing JSON in feed response: {e}")
    return
  }

  logN($"Feed received successfully ({result.len()} items)")
  let arr = result.map(mkInfo).filter(@(v) v != null)
  arr.sort(sortNewsfeed)
  newsfeed.set(arr)
  updateUnreadArticles()
  receivedNewsFeedLang.value = shortLang
})

function requestNewsFeed() {
  let currTimeMsec = get_time_msec()
  if (requestMadeTime.get() > 0
      && (currTimeMsec - requestMadeTime.get() < MSEC_BETWEEN_REQUESTS))
    return

  httpRequest({
    method = "GET"
    url = getFeedUrl
    context = shortLang
    respEventId = NEWSFEED_RECEIVED
  })
  requestMadeTime.set(currTimeMsec)
}

isMainMenuAttached.subscribe(@(v) v ? requestNewsFeed() : null)

let ERROR_PAGE = {
  id = EMPTY_PAGE_ID
  title = loc("browser/error_load_url") 
  content = [ { v = loc("yn1/error/80022B30") } ] 
}

eventbus_subscribe(ARTICLE_RECEIVED, function onArticleReceived(response) {
  let { status = -1, http_code = -1, context = null } = response
  let { id = null, lang = null } = context
  if (lang != shortLang)
    return 

  if (status != HTTP_SUCCESS || http_code < 200 || 300 <= http_code || id == null) {
    logN($"Error getting article #{id} response (http_code = {response?.http_code}, status = {status})")
    if (id != null)
      receivedArticles.mutate(@(v) v[id] <- ERROR_PAGE)
    return
  }

  local result = null
  try {
    result = parse_json(response.body.as_string()).result
  }
  catch(e) {
    logN($"Error parsing JSON in article #{id} response: {e}")
    receivedArticles.mutate(@(v) v[id] <- ERROR_PAGE)
    return
  }

  logN($"News article #{id} received successfully")
  receivedArticles.mutate(@(v) v[id] <- result)
})

function requestNewsArticle(id) {
  if (id == null || (receivedArticles.get()?[id].id ?? EMPTY_PAGE_ID) != EMPTY_PAGE_ID)
    return

  if (id in receivedArticles.get())
    receivedArticles.mutate(@(v) v.$rawdelete(id))

  httpRequest({
    method = "GET"
    url = getArticleUrl(id)
    context = { id, lang = shortLang }
    respEventId = ARTICLE_RECEIVED
  })
}

function changeArticle(delta = 1) {
  if (newsfeed.get().len() == 0)
    return
  let nextIdx = clamp(curArticleIdx.get() - delta, 0, newsfeed.get().len() - 1)
  let item = newsfeed.get()[nextIdx]
  markCurArticleSeen()
  playerSelectedArticleId.set(item.id)
}

let openNewsWnd = @() isNewsWndOpened.set(true)
let openNewsWndIfNeed = @() needShowNewsWnd.get() ? openNewsWnd() : null
needShowNewsWnd.subscribe(@(v) v ? setTimeout(0.1, openNewsWndIfNeed) : clearTimer(openNewsWndIfNeed))

function openNewsWndTagged(tag) {
  let article = newsfeed.get().findvalue(@(v) v.tags?.contains(tag))
  if (article)
    playerSelectedArticleId.set(article.id)
  else {
    logN($"No news article found with tag: \"{tag}\"")
    if (DBGLEVEL > 0)
      openMsgBox({
        text = $"DEBUG: No news article found with tag:\n\"{tag}\""
        buttons = [
          { text = loc("gblk/saveError/copy"), cb = @() set_clipboard_text(tag) }
          { id = "ok", styleId = "PRIMARY", isDefault = true }
        ]
      })
  }
  openNewsWnd()
}

let requestCurArticle = @() requestNewsArticle(curArticleId.get())
isFeedReceived.subscribe(function(value) {
  if (value && (haveUnseenArticles.get() || isNewsWndOpened.get()))
    requestCurArticle()
})
isNewsWndOpened.subscribe(@(v) v ? requestCurArticle() : null)
curArticleId.subscribe(@(v) isNewsWndOpened.get() ? requestNewsArticle(v) : null)
if (isLoggedIn.get() && isFeedReceived.get() && (isNewsWndOpened.get() || haveUnseenArticles.get()))
  requestCurArticle()

register_command(@() saveLastSeenId(0), "ui.resetNewsSeen")

register_command(function(count) {
  let news = clone newsfeed.get()
  news.sort(@(a, b) b.id <=> a.id)
  saveLastSeenId(news?[count]?.id ?? 0)
}, "ui.resetNewsSeenOnlyLast")

return {
  isNewsWndOpened
  newsfeed
  playerSelectedArticleId
  curArticleId
  curArticleIdx
  curArticleContent
  isFeedReceived

  openNewsWnd
  closeNewsWnd = @() isNewsWndOpened.set(false)
  openNewsWndTagged

  unreadArticles
  markCurArticleSeen

  articlesPerPage
  pagesCount
  curPageIdx
  nextArticle = @() changeArticle(1)
  prevArticle = @() changeArticle(-1)
  curNewsStyle
  fontsCfg
}
