local C=require "AIGTown/Config"
local L={}
-- Exact integer arithmetic below 2^53, including the PRNG multiplication.
-- No global ZombRand calls; results depend only on seed and original container slot.
function L.items(x,y,index,room,kind,z)
    local n=(C.seed+x*7381+y*19391+index*83491+(z or 0)*104729)%2147483647
    local pool
    if kind=="cashregister" then pool={"Base.Money","Base.Pen","Base.SheetPaper2"}
    elseif room=="istr_music" then pool={"Base.GuitarPick","Base.Drumstick","Base.Magazine_Music","Base.GuitarAcoustic","Base.Notebook"}
    elseif room=="istr_workshop" then pool={"Base.Hammer","Base.Screwdriver","Base.NailsBox","Base.DuctTape","Base.BookCarpentry1","Base.BookMechanic1","Base.WeldingMask"}
    elseif room=="istr_penthouse" then pool={"Base.Magazine_Art","Base.SewingKit","Base.Book","Base.Notebook","Base.Paintbrush"}
    elseif kind=="fridge" or kind=="freezer" then pool={"Base.Apple","Base.Bread","Base.Steak","Base.WaterBottle","Base.Tomato","Base.Cabbage"}
    elseif room=="istr_shed" or room=="istr_farmstore" then pool={"Base.HandShovel","Base.WateredCan","Base.AnimalFeedBag","Base.HayTuft","Base.CarrotSeed","Base.CabbageSeed","Base.BroccoliSeed"}
    elseif room=="istr_gallery" then pool={"Base.Paintbrush","Base.Magazine_Art","Base.Notebook","Base.Pen","Base.SheetPaper2"}
    elseif room=="istr_seedlibrary" then pool={"Base.CarrotSeed","Base.CabbageSeed","Base.BroccoliSeed","Base.HandShovel","Base.WateredCan"}
    elseif room=="istr_library" then pool={"Base.Book","Base.Magazine_Hobby","Base.BookCarpentry1","Base.BookCarpentry2","Base.BookCarpentry5","Base.BookMechanic1","Base.Notebook"}
    elseif room=="istr_rehearsalhall" then pool={"Base.GuitarPick","Base.Drumstick","Base.Magazine_Music","Base.GuitarAcoustic","Base.GuitarElectric","Base.Notebook"}
    elseif room=="istr_repairhall" then pool={"Base.Hammer","Base.Screwdriver","Base.NailsBox","Base.DuctTape","Base.BookCarpentry5","Base.WeldingMask"}
    elseif room=="istr_foodhall" then pool={"Base.Apple","Base.Bread","Base.WaterBottle","Base.TinnedBeans","Base.Tomato","Base.Cabbage"}
    elseif room=="istr_laundry" then pool={"Base.Soap2","Base.Sheet","Base.Socks_Ankle"}
    elseif room=="istr_storage" then pool={"Base.Soap2","Base.Sheet","Base.DuctTape","Base.WaterBottle","Base.SewingKit"}
    elseif (room=="istr_hardware" or room=="istr_garagestorage" or room=="istr_mechanic" or room=="istr_warehouse" or room=="istr_stockroom") then pool={"Base.NailsBox","Base.Hammer","Base.Screwdriver","Base.DuctTape"}
    elseif room=="istr_pharmacy" or room=="istr_bathroom" then pool={"Base.Bandage","Base.AlcoholWipes","Base.Disinfectant","Base.Pills"}
    elseif room=="istr_homeoffice" or room=="istr_office" then pool={"Base.Book","Base.Pen","Base.Notebook","Base.SheetPaper2"}
    elseif room=="istr_bookshop" or room=="istr_bedroom" then pool={"Base.Book","Base.Pen","Base.Notebook","Base.Socks_Ankle"}
    elseif room=="istr_livingroom" or room=="istr_common" then pool={"Base.Book","Base.Magazine_Hobby","Base.ChessBlack","Base.ChessWhite","Base.Notebook","Base.SewingKit","Base.Apple"}
    else pool={"Base.TinnedBeans","Base.CannedCorn","Base.TinOpener","Base.WaterBottle","Base.CannedCarrots","Base.Apple","Base.Bread"} end
    local out={}
    for i=1,C.itemsPerSlot do n=(n*16807)%2147483647;out[i]=pool[(n%#pool)+1] end
    return out
end
return L
