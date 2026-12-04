local S={}
S.profiles={
 gardener={title="The seed exchange",text="Mara keeps the good seeds in the dry corner. Take a packet, bring back something you grew. The crooked pots are the ones she likes.",items={"Base.CarrotSeed","Base.CabbageSeed","Base.HandShovel","Base.WateredCan"}},
 musician={title="One more take",text="We were arguing about the ending again. Jo left the guitar for whoever comes next. Practice upstairs when the curtains are closed; the quiet room is next door.",items={"Base.GuitarPick","Base.Magazine_Music","Base.Drumstick","Base.GuitarAcoustic"}},
 maker={title="Fixed, mostly",text="The repair bench is everyone's. Put the sharp tools back in the tray. The blue tape means it works; the other tape means ask first.",items={"Base.Hammer","Base.Screwdriver","Base.DuctTape","Base.BookCarpentry2"}},
 reader={title="No due dates",text="Someone keeps leaving flowers between the pages. Please keep doing that. Take the book you're halfway through; nobody here is counting.",items={"Base.Book","Base.Magazine_Art","Base.Pen","Base.BookCarpentry1"}},
 host={title="Save me a chair",text="The good plates went upstairs. Leave the grill off when you're finished, and keep one chair for the person who always arrives late.",items={"Base.Apple","Base.Bread","Base.WaterBottle","Base.CannedCorn"}},
 collector={title="Small things worth keeping",text="It looked like junk to everyone else. Nell sorted it by colour anyway. There's a little repairable treasure in almost every room.",items={"Base.Magazine_Hobby","Base.Paintbrush","Base.SewingKit","Base.Notebook"}},
 clothes={title="Still warm from the dryer",text="The clean pile is on the left. Probably. Someone borrowed a shirt and left a better one. Close the curtains if you're changing.",items={"Base.Tshirt_Rock","Base.Trousers_JeanBaggy","Base.Socks_Ankle","Base.Soap2"}},
 market={title="The honesty counter",text="Displays change with whoever is looking after the shop. Everything here is for taking, trading, or bringing back better. The till is mostly receipts and spare change.",items={"Base.CannedCorn","Base.TinnedBeans","Base.Apple","Base.TinOpener"}},
 chess={title="Your move",text="White was winning until someone called supper. Leave the board if you want to finish it. The spare pieces are for anyone missing one.",items={"Base.ChessWhite","Base.ChessBlack","Base.ChessWhite","Base.ChessBlack"}},
 ["roof-supper"]={title="Dinner above the street",text="The food is for everybody. We brought extra chairs because someone always brings a friend. Close the roof door when the wind picks up.",items={"Base.Burger","Base.Apple","Base.Bread","Base.WaterBottle"}},
 ["alley-salvage"]={title="Too good for the dumpster",text="This pile was set aside for repair. We meant to get to it after the rain. Please leave the recycling clear; someone still comes through here.",items={"Base.Screwdriver","Base.DuctTape","Base.NailsBox","Base.Magazine_Car"}},
}
S.profiles.music=S.profiles.musician;S.profiles.workshop=S.profiles.maker
S.profiles['art-studio']={title='Wet paint, open door',text='The courtyard exhibition is still taking shape. Borrow the brushes; leave a space on the wall for whoever arrives tomorrow.',items={'Base.Paintbrush','Base.Magazine_Art','Base.SheetPaper2','Base.Pen'}}
S.profiles['seed-exchange']={title='A row for everybody',text='The beds are labelled by crop, not by owner. Pick what is ready, water what is thirsty, and keep a few seeds for the next season.',items={'Base.CarrotSeed','Base.CabbageSeed','Base.BroccoliSeed','Base.Notebook'}}
S.profiles['repair-project']={title='Back on the workbench',text='We found the missing part. Almost. The shared tools belong here; the finished repairs go out into the courtyard.',items={'Base.Screwdriver','Base.DuctTape','Base.NailsBox','Base.Notebook'}}
S.profiles['rehearsal']={title='After the second chorus',text='The next rehearsal starts after supper. Bring an instrument, or just a chair. Bedrooms upstairs are the quiet part of the building.',items={'Base.GuitarPick','Base.Drumstick','Base.Magazine_Music','Base.Notebook'}}
S.profiles['shared-supper']={title='Enough for the next person',text='Take a plate. Leave the big table clear for dinner, and put clean dishes back where anyone can find them.',items={'Base.Apple','Base.Bread','Base.WaterBottle','Base.CannedCorn'}}
S.profiles['reading-circle']={title='Keep your place',text='There are no due dates. Someone left their notes beside the chairs; someone else keeps adding better questions.',items={'Base.Book','Base.Notebook','Base.Pen','Base.Magazine_Hobby'}}
S.profiles['farm-harvest']={title='Picked this morning',text='The shed holds tools and spare seed. Vegetables on this side are for everyone. Please latch the pasture gate behind you.',items={'Base.Carrots','Base.Cabbage','Base.Tomato','Base.Apple'}}
S.profiles.cookout={title="A plate for the neighbour",text="We put the grill where you can smell it from the sidewalk. Food is on the table. Sit down, even if you only meant to pass through.",items={"Base.Burger","Base.Apple","Base.Bread","Base.WaterBottle"}}
function S.items(kind,x,y,z)
 local p=assert(S.profiles[kind],kind);local out={};local n=(x*7381+y*19391+z*104729)%2147483647
 if kind=="chess" then return {"Base.CheckerBoard","Base.ChessWhite","Base.ChessBlack"},p end
 for i=1,3 do out[i]=p.items[(n+i)%#p.items+1] end
 -- A rarer fourth find gives different destinations different practical rewards.
 if kind=="workshop" or kind=="maker" then out[4]=(n%7==0) and "Base.BookCarpentry5" or "Base.BookMechanic1"
 elseif kind=="music" or kind=="musician" then out[4]=(n%5==0) and "Base.GuitarElectric" or "Base.GuitarPick"
 elseif kind=="gardener" then out[4]="Base.BroccoliSeed"
 elseif kind=="reader" then out[4]=(n%7==0) and "Base.BookMechanic5" or "Base.Magazine"
 end
 return out,p
end
return S
