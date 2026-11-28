local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")
local configuration = TextChatService:WaitForChild("ChatWindowConfiguration")
local tags = {
 Tester = '<font color="#8EDCFF">[' .. utf8.char(0x2699) .. ' Tester]</font>, ',
 Developer = '<font color="#FFC46B">[' .. utf8.char(0x1F6E0) .. ' Developer]</font>, ',
}
TextChatService.OnChatWindowAdded = function(message)
 if not message.TextSource then return nil end
 local player = Players:GetPlayerByUserId(message.TextSource.UserId)
 if not player then return nil end
 local tag = tags[player:GetAttribute("ChatRole")]
 if not tag then return nil end
 local properties = configuration:DeriveNewMessageProperties()
 properties.PrefixText = tag .. message.PrefixText
 return properties
end
