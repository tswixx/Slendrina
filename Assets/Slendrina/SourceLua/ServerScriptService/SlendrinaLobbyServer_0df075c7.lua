local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local root=ReplicatedStorage:WaitForChild("SlendrinaMenu")
local Config=require(root:WaitForChild("Config"))
local remotes=root:WaitForChild("Remotes")
local Request=remotes:WaitForChild("LobbyRequest")
local StateEvent=remotes:WaitForChild("LobbyState")
local startHook=game:GetService("ServerStorage"):WaitForChild("MenuServerHooks"):WaitForChild("StartPlayer")

local lobbies={}
local lobbyOf={}
local nextId=0
local lastCall={}

local playable={}
for _,c in Config.Chapters do if c.Playable then playable[c.Id]=true end end
local validDifficulty={}
for _,d in Config.Difficulties do validDifficulty[d]=true end

local function snapshot()
 local list={}
 for _,lobby in lobbies do
  local members={}
  for _,p in lobby.Members do table.insert(members,{UserId=p.UserId,Name=p.DisplayName}) end
  table.insert(list,{Id=lobby.Id,Owner=lobby.Owner.UserId,OwnerName=lobby.Owner.DisplayName,Members=members,Chapter=lobby.Chapter,Difficulty=lobby.Difficulty,Max=Config.MaxLobbySize})
 end
 table.sort(list,function(a,b) return a.Id<b.Id end)
 return list
end
local function broadcast() StateEvent:FireAllClients(snapshot()) end

local function leave(player,silent)
 local lobby=lobbyOf[player]
 if not lobby then return end
 lobbyOf[player]=nil
 local i=table.find(lobby.Members,player)
 if i then table.remove(lobby.Members,i) end
 if #lobby.Members==0 then
  lobbies[lobby.Id]=nil
 elseif lobby.Owner==player then
  lobby.Owner=lobby.Members[1]
 end
 if not silent then broadcast() end
end

local function canUseMenu(player)
 return player:GetAttribute("GameStarted")~=true
end

local actions={}
function actions.Get(player) return true,snapshot() end
function actions.Create(player)
 if not canUseMenu(player) then return false,"You are already playing." end
 leave(player,true)
 nextId+=1
 local lobby={Id=nextId,Owner=player,Members={player},Chapter=nil,Difficulty=Config.DefaultDifficulty}
 lobbies[lobby.Id]=lobby lobbyOf[player]=lobby
 broadcast()
 return true
end
function actions.Join(player,id)
 local lobby=lobbies[id]
 if not lobby then return false,"That server no longer exists." end
 if lobbyOf[player]==lobby then return true end
 if #lobby.Members>=Config.MaxLobbySize then return false,"That server is full." end
 if not canUseMenu(player) then return false,"You are already playing." end
 leave(player,true)
 table.insert(lobby.Members,player) lobbyOf[player]=lobby
 broadcast()
 return true
end
function actions.Leave(player) leave(player) return true end
function actions.SetChapter(player,chapterId)
 local lobby=lobbyOf[player]
 if not lobby or lobby.Owner~=player then return false,"Only the server owner can pick the map." end
 if not playable[chapterId] then return false,"That chapter isn't available yet." end
 lobby.Chapter=chapterId broadcast()
 return true
end
function actions.SetDifficulty(player,difficulty)
 local lobby=lobbyOf[player]
 if not lobby or lobby.Owner~=player then return false,"Only the server owner can pick the difficulty." end
 if not validDifficulty[difficulty] then return false end
 lobby.Difficulty=difficulty broadcast()
 return true
end
function actions.Start(player,difficulty)
 if validDifficulty[difficulty] and lobbyOf[player] and lobbyOf[player].Owner==player then lobbyOf[player].Difficulty=difficulty end
 local lobby=lobbyOf[player]
 if not lobby or lobby.Owner~=player then return false,"Only the server owner can start." end
 if not lobby.Chapter then return false,"Pick a chapter first." end
 local members=table.clone(lobby.Members)
 lobbies[lobby.Id]=nil
 for _,p in members do lobbyOf[p]=nil p:SetAttribute("SessionId","lobby"..lobby.Id) end
 broadcast()
 for _,p in members do
  task.spawn(function()
   local ok,started=pcall(function() return startHook:Invoke(p,lobby.Difficulty,lobby.Chapter) end)
   if not (ok and started) then StateEvent:FireClient(p,nil,"Couldn't start for you — try again.") end
  end)
 end
 return true
end

Request.OnServerInvoke=function(player,action,arg)
 if type(action)~="string" or not actions[action] then return false end
 if action~="Get" then
  if os.clock()-(lastCall[player] or 0)<0.25 then return false,"Slow down." end
  lastCall[player]=os.clock()
 end
 return actions[action](player,arg)
end

local function watch(player)
 player:GetAttributeChangedSignal("GameStarted"):Connect(function()
  if player:GetAttribute("GameStarted")==true then leave(player) end
 end)
end
Players.PlayerAdded:Connect(watch)
for _,p in Players:GetPlayers() do watch(p) end
Players.PlayerRemoving:Connect(function(p) leave(p) lastCall[p]=nil end)
