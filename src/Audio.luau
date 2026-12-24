-- Stock Roblox Creator Store non-music effects. No downloads outside Roblox.
local Audio={}
local bank={}
local loops={}
local rand=Random.new(117)
local sounds={
	step={9116669896,3,1}, servo={9118332358,2,1}, air={9113059730,3,1},
	cannon={9114727096,5,2}, hammer={9116673438,3,2}, shell={9116673915,3,1},
	crash={9116546325,2,2}, ring={9125669566,2,1},
	shop={9112890299,1}, fire={9112780462,1},
}
local function sound(parent,id,looped)
	local s=Instance.new('Sound')
	s.SoundId=id;s.Volume=0;s.Looped=looped;s.Parent=parent
	return s
end
function Audio.init(service)
	local group=Instance.new('SoundGroup')
	group.Name='Mill';group.Volume=.87;group.Parent=service
	local limiter=Instance.new('CompressorSoundEffect')
	limiter.Threshold=-9;limiter.Ratio=5;limiter.Attack=.01;limiter.Release=.18;limiter.Parent=group
	for key,params in sounds do
		local pool={idx=0}
		bank[key]=pool
		for j=1,params[2] do
			local s=sound(service,'rbxassetid://'..params[1],params[3]==nil)
			s.SoundGroup=group
			if params[3] then
				local path=params[3]==1 and 'action_jump_land.mp3' or 'impact_explosion_03.mp3'
				local alt=sound(service,'rbxasset://sounds/'..path,false)
				alt.SoundGroup=group;pool[j]={s,alt}
			else
				s.PlaybackSpeed=key=='fire' and .84 or .72
				s:Play();loops[key]=s
			end
		end
	end
end
function Audio.play(name,volume,pitch)
	local pool=bank[name]
	pool.idx=pool.idx%#pool+1
	local pair=pool[pool.idx]
	local s=pair[1].IsLoaded and pair[1] or pair[2]
	s.Volume=volume*(s==pair[2] and .52 or 1)
	s.PlaybackSpeed=pitch*rand:NextNumber(.955,1.045)
	s.TimePosition=0;s:Play()
end
function Audio.mix(z,cab,paused)
	local level=paused and .1 or (cab and .58 or 1)
	loops.shop.Volume=.13*level
	loops.fire.Volume=level*(.048+.21*(math.abs(z)/81)^2)
end
return Audio
