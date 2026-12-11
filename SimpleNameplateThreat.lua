local addonName = ...
local defaults = {font=1,size=20,align=2,side=1,x=0,y=0,mode=1,safe={0.3,1,0.3},warning={1,0.82,0.2},aggro={1,0.25,0.25}}
local fonts = {{"Default",STANDARD_TEXT_FONT},{"Friz Quadrata","Fonts\\FRIZQT__.TTF"},{"Arial Narrow","Fonts\\ARIALN.TTF"},{"Morpheus","Fonts\\MORPHEUS.TTF"},{"Skurri","Fonts\\SKURRI.TTF"}}
local db
local frame=CreateFrame("Frame",nil,UIParent)
frame:SetSize(1,1)
frame:SetFrameStrata("HIGH")
frame:EnableMouse(false)
local label=frame:CreateFontString(nil,"OVERLAY")
frame:Hide()
local function Update()
 if not db then return end
 if not UnitExists("target") or not UnitCanAttack("player","target") then frame:Hide(); return end
 local plate=C_NamePlate and C_NamePlate.GetNamePlateForUnit("target")
 if not plate or not plate:IsVisible() then frame:Hide(); return end
 local threat=UnitThreatPercentageOfLead("player","target")
 if (issecretvalue and issecretvalue(threat)) or type(threat)~="number" then frame:Hide(); return end
 local tank=db.mode==2 or (db.mode==3 and UnitGroupRolesAssigned and UnitGroupRolesAssigned("player")=="TANK")
 local color=threat>=100 and (tank and db.safe or db.aggro) or (threat>=80 and db.warning or (tank and db.aggro or db.safe))
 local suffix=({"LEFT","","RIGHT"})[db.align]
 local a,b="BOTTOM"..suffix,"TOP"..suffix
 local offset=4
 if db.side==2 then a,b=b,a; offset=-4 end
 frame:ClearAllPoints(); frame:SetPoint("CENTER",plate,b,db.x,offset+db.y)
 label:ClearAllPoints(); label:SetPoint(a,frame,"CENTER")
 label:SetText(string.format("%.0f%%",threat)); label:SetTextColor(unpack(color)); frame:Show()
end
local function Apply()
 local ok=label:SetFont(fonts[db.font][2],db.size,"OUTLINE")
 if not ok then label:SetFont(STANDARD_TEXT_FONT,db.size,"OUTLINE") end
 Update()
end
local panel=CreateFrame("Frame","SimpleNameplateThreatOptions",UIParent)
panel.name="Simple Nameplate Threat"
local function Build()
 local title=panel:CreateFontString(nil,"ARTWORK","GameFontNormalLarge"); title:SetPoint("TOPLEFT",16,-16); title:SetText(panel.name)
 local hint=panel:CreateFontString(nil,"ARTWORK","GameFontHighlightSmall"); hint:SetPoint("TOPLEFT",16,-42); hint:SetText("Target nameplate threat | Changes apply immediately")
 local function caption(name,y)
  local t=panel:CreateFontString(nil,"ARTWORK","GameFontNormal"); t:SetPoint("TOPLEFT",16,y); t:SetText(name)
 end
 local refresh={}
 local function choice(name,key,values,y)
  caption(name,y)
  local b=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate"); b:SetSize(180,24); b:SetPoint("TOPLEFT",155,y+5)
  local function sync() b:SetText(values[db[key]]) end
  b:SetScript("OnClick",function() db[key]=db[key]%#values+1; sync(); Apply() end)
  refresh[#refresh+1]=sync
 end
 local function number(name,key,lo,hi,y)
  caption(name,y)
  local e = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
  e:SetSize(75, 24)
  e:SetPoint("TOPLEFT", 160, y + 5)
  e:SetAutoFocus(false)
  e:SetFontObject(GameFontHighlightSmall)

  local function sync()
   e:SetText(tostring(db[key]))
   e:SetCursorPosition(0)
  end

  local cancelEdit = false
  local function commit(self)
   local value = not cancelEdit and tonumber(self:GetText())
   if value then
    db[key] = math.max(lo, math.min(hi, math.floor(value + 0.5)))
   end
   sync()
   if value then Apply() end
  end

  e:HookScript("OnEditFocusLost", commit)
  e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  e:SetScript("OnEscapePressed", function(self)
   cancelEdit = true
   self:ClearFocus()
   cancelEdit = false
  end)
  refresh[#refresh+1]=sync
 end
 local names={}; for i,f in ipairs(fonts) do names[i]=f[1] end
 choice("Font", "font",names,-78); number("Font size","size",8,72,-112)
 choice("Alignment","align",{"Left","Center","Right"},-146); choice("Position","side",{"Above","Below"},-180)
 number("Horizontal offset","x",-500,500,-214); number("Vertical offset","y",-500,500,-248)
 choice("Mode","mode",{"DPS","Tank","Auto (group role)"},-282)
 local function color(name,key,y)
  caption(name,y)
  local b=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate"); b:SetSize(110,24); b:SetPoint("TOPLEFT",155,y+5); b:SetText("Choose color")
  local sw=b:CreateTexture(nil,"OVERLAY"); sw:SetSize(22,22); sw:SetPoint("LEFT",b,"RIGHT",8,0)
  local function sync() if sw.SetColorTexture then sw:SetColorTexture(unpack(db[key])) else sw:SetTexture(unpack(db[key])) end end
  b:SetScript("OnClick",function()
   local old={unpack(db[key])}; local picker=ColorPickerFrame
   local function change() db[key]={picker:GetColorRGB()}; sync(); Apply() end
   local function cancel() db[key]=old; sync(); Apply() end
   if picker.SetupColorPickerAndShow then picker:SetupColorPickerAndShow({r=old[1],g=old[2],b=old[3],hasOpacity=false,swatchFunc=change,cancelFunc=cancel})
   else picker:Hide(); picker.hasOpacity=false; picker.func=change; picker.cancelFunc=cancel; picker:SetColorRGB(unpack(old)); picker:Show() end
  end)
  refresh[#refresh+1]=sync
 end
 color("Safe","safe",-316); color("Warning","warning",-350); color("Aggro","aggro",-384)
 local reset=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate"); reset:SetSize(140,24); reset:SetPoint("TOPLEFT",16,-420); reset:SetText("Reset defaults")
 reset:SetScript("OnClick",function() for k,v in pairs(defaults) do db[k]=type(v)=="table" and {unpack(v)} or v end; for _,f in ipairs(refresh) do f() end; Apply() end)
 local function SyncControls()
  for _,f in ipairs(refresh) do f() end
 end
 panel.refresh=SyncControls
 panel.OnRefresh=SyncControls
 panel:HookScript("OnShow",function(self)
  SyncControls()
  self:SetScript("OnUpdate",function(p) p:SetScript("OnUpdate",nil); SyncControls() end)
 end)
 SyncControls()
end
local category
local driver=CreateFrame("Frame")
driver:RegisterEvent("ADDON_LOADED")
driver:RegisterEvent("PLAYER_TARGET_CHANGED")
driver:RegisterEvent("NAME_PLATE_UNIT_ADDED")
driver:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
driver:SetScript("OnEvent",function(self,event,arg)
 if event=="ADDON_LOADED" then
  if arg~=addonName then return end
  if type(SimpleNameplateThreatDB)~="table" then SimpleNameplateThreatDB={} end; db=SimpleNameplateThreatDB
  for k,v in pairs(defaults) do if type(db[k])~=type(v) then db[k]=type(v)=="table" and {unpack(v)} or v end end
  for k,max in pairs({font=#fonts,align=3,side=2,mode=3}) do if db[k]<1 or db[k]>max or db[k]%1~=0 then db[k]=defaults[k] end end
  Build(); Apply()
  if Settings and Settings.RegisterCanvasLayoutCategory then category=Settings.RegisterCanvasLayoutCategory(panel,panel.name); Settings.RegisterAddOnCategory(category)
  elseif InterfaceOptions_AddCategory then InterfaceOptions_AddCategory(panel) end
  SLASH_SIMPLENAMEPLATETHREAT1="/st"; SlashCmdList.SIMPLENAMEPLATETHREAT=function() if category and Settings.OpenToCategory then Settings.OpenToCategory(category:GetID()) elseif InterfaceOptionsFrame_OpenToCategory then InterfaceOptionsFrame_OpenToCategory(panel); InterfaceOptionsFrame_OpenToCategory(panel) else panel:SetSize(400,470); panel:SetPoint("CENTER"); panel:SetFrameStrata("DIALOG"); panel:Show() end end
  self:UnregisterEvent("ADDON_LOADED")
 else Update() end
end)
local elapsed=0
driver:SetScript("OnUpdate",function(self,dt) elapsed=elapsed+dt; if elapsed>=0.2 then elapsed=0; Update() end end)
