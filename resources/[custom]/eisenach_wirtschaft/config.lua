
Config = {}
Config.CompanyFee = 2500
Config.CompanyTypes = { 'handwerk', 'transport', 'gastronomie', 'reinigung' }
Config.Leases = {
    { id = 'tankstelle', label = 'Tankstelle Eisenach', rent = 3000 },
    { id = 'werkstatt', label = 'Werkstatt Eisenach', rent = 2500 },
    { id = 'kiosk', label = 'Kiosk Bahnhof', rent = 1200 },
    { id = 'supermarkt', label = 'Supermarkt Eisenach', rent = 4000 },
}
Config.Restaurant = { x = -560.0, y = -260.0, z = 38.0, dishes = {
    { name = 'Thueringer Bratwurst', price = 9.50 }, { name = 'Kloesse mit Roulade', price = 16.90 },
    { name = 'Kartoffelsuppe', price = 7.50 }, { name = 'Kaffee und Kuchen', price = 6.50 },
} }
Config.ChristmasMarket = { enabled = true, x = -540.0, y = -230.0, z = 38.0, openHour = 10, closeHour = 22 }
Config.PetShop = { x = -700.0, y = -1000.0, z = 29.0, dog = 450, cat = 250 }
Config.Workbench = { x = -347.0, y = -133.0, z = 39.0 }

Config.SupplyDeliveryMinutes = 10
Config.SupplyMaxAmount = 500
Config.CompanyNpcSalePercent = 80
Config.CompanySaleCooldownSec = 60
