from "dagor.localize" import loc
from "types" import Function


const unknownImage = "ui/gameuiskin#icon_primary_attention.svg"

let presentationCtors = { 
  getPuzzleName = @(name) @(idx) loc($"puzzle/{name}/{idx + 1}/name")
  getPuzzleDesc = @(name) @(idx) loc($"puzzle/{name}/{idx + 1}/desc")
  bg = "ui/images/collections/collection_s38_bg.avif"
  mainScreenOffset = [0, 60]
  alignRewardsToFrame = false
  puzzleBg = "ui/images/collections/collection_s38_bg_board.avif"
  puzzleBgSize = [1288, 953]
  puzzleBgExtensions = [
    { x = 6, width = 43 }
    { x = 1239, width = 43 }
  ]
  puzzleTexSize = [1920, 1080]
  puzzleScreenSize = [1200, 675]
  puzzleScreenOffset = [0, -120]
  paginatorOffsetY = 40
  dupesInfoPiece = [0, 4] 
  puzzles = []
  helpWndConfig = {
    pId = 0
    pieces = [
      "", "", "",
      "", "", "uncommon",
      "rare", "rare", "classified"
    ]
  }
}

let presentations = {
  main_s38 = {
    puzzles = [
      "ui/images/collections/puzzle_s38_01.avif"
      "ui/images/collections/puzzle_s38_02.avif"
      "ui/images/collections/puzzle_s38_03.avif"
      "ui/images/collections/puzzle_s38_04.avif"
      "ui/images/collections/puzzle_s38_05.avif"
      "ui/images/collections/puzzle_s38_06.avif"
      "ui/images/collections/puzzle_s38_07.avif"
      "ui/images/collections/puzzle_s38_08.avif"
      "ui/images/collections/puzzle_s38_09.avif"
    ]
  }
  main_s41 = {
    bg = "ui/images/collections/collection_s41_bg.avif"
    mainScreenOffset = [100, -50]
    alignRewardsToFrame = true
    puzzleBg = "ui/images/collections/collection_s41_bg_board.avif"
    puzzleBgSize = [1160, 736]
    puzzleBgExtensions = []
    puzzleScreenSize = [1056, 594]
    puzzleScreenOffset = [0, -36]
    paginatorOffsetY = 12
    puzzles = [
      "ui/images/collections/puzzle_s41_01.avif"
      "ui/images/collections/puzzle_s41_02.avif"
      "ui/images/collections/puzzle_s41_03.avif"
      "ui/images/collections/puzzle_s41_04.avif"
      "ui/images/collections/puzzle_s41_05.avif"
      "ui/images/collections/puzzle_s41_06.avif"
      "ui/images/collections/puzzle_s41_07.avif"
      "ui/images/collections/puzzle_s41_08.avif"
      "ui/images/collections/puzzle_s41_09.avif"
    ]
  }
}

let cache = {}
function mkPresentation(name) {
  let res = { name, ...presentations?[name] }
  foreach (k, v in presentationCtors)
    if (k not in res)
      res[k] <- v instanceof Function ? v(name) : v
  return freeze(res)
}

function getCollectionPresentation(name) {
  let n = name ?? ""
  if (n not in cache)
    cache[n] <- mkPresentation(n)
  return cache[n]
}

return {
  getCollectionPresentation
  getPuzzleImage = @(collectionId, puzzleId) getCollectionPresentation(collectionId).puzzles?[puzzleId] ?? unknownImage
}