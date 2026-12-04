AIG = AIG or {}

function AIG.showWindow(window)
    window:setVisible(true)
    window:bringToTop()
end

function AIG.openDialog(preview,dialog)
    dialog:initialise()
    dialog:addToUIManager()
    preview:setVisible(false)
    AIG.showWindow(dialog)
end

function AIG.closeDialog(dialog)
    dialog:setVisible(false)
    dialog:removeFromUIManager()
    AIG.showWindow(dialog.preview)
end
