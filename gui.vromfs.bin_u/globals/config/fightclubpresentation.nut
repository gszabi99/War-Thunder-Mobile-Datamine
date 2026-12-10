let defPresentation = {
  bg = "ui/images/event_bg.avif"
}

let presentations = {
  tanks = { bg = "ui/images/blueprint_folder_bg_tanks.avif" }
  air = { bg = "ui/images/air_beta_access_bg.avif" }
  ships = { bg = "ui/images/ship_blueprint_bg.avif" }
}

return {
  getFightClubPresentation = @(fcId) presentations?[fcId] ?? defPresentation
}