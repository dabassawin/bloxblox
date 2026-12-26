--!strict
-- Both languages share the same keys. Names and rarity labels live with their catalog records.
local C=require(script.Parent.Config)
local T={}
local strings:{[string]:{string}}={
	drop={"DROP","หย่อน"}, meter={"Tap at the top!","แตะเมื่อถึงด้านบน!"}, hold={"Locking in…","กำลังล็อก…"},
	now={"TAP!","แตะ!"}, grab={"Tap when a shadow is under the claw","แตะเมื่อเงาอยู่ใต้กรงเล็บ"},
	pass={"Tap anywhere to grab","แตะที่ไหนก็ได้เพื่อจับ"}, rescue={"Rescue catch","จับสำรองให้แล้ว"},
	lift={"Got it!","จับได้แล้ว!"}, auto={"Auto","อัตโนมัติ"}, odds={"Odds","โอกาส"}, skip={"Skip","ข้าม"},
	year={"year ago","ปีก่อน"}, years={"years ago","ปีก่อน"}, starter={"Starter luck","โชคเริ่มต้น"}, luck={"Luck","โชค"},
	known={"Collected","จับได้แล้ว"}, new={"NEW!","ใหม่!"}, one={"1 in ","1 ใน "},
	sec={"/s","/วิ"}, well={"Plaza","ลานกลาง"}, home={"Home","กลับบ้าน"}, wind={"Wind","ไขลาน"},
	shop={"Shop","ร้านค้า"}, museum={"Museum","พิพิธภัณฑ์"}, quests={"Quests","ภารกิจ"}, index={"Index","สมุดสะสม"},
	power={"Wind power","พลังไขลาน"}, next={"Next","ถัดไป"}, max={"MAX","สูงสุด"}, upgrade={"Upgrade","อัปเกรด"},
	storm={"Time Storm","พายุเวลา"}, stormIn={"Storm in","พายุใน"}, gear={"Tap for 2× XP","แตะรับ XP ×2"},
	boost={"Double XP!","XP สองเท่า!"}, winding={"Winding","กำลังไขลาน"}, goal={"Reach","ไปให้ถึง"},
	first={"Try your first drop!","ลองหย่อนครั้งแรก!"}, train={"Wind your clock","ไขลานนาฬิกา"},
	upClock={"Upgrade your clock","อัปเกรดนาฬิกา"}, castle={"Drop in Castle Age!","หย่อนในยุคปราสาท!"},
	open={"Unlocked!","ปลดล็อกแล้ว!"}, gain={"Earned","ได้รับ"}, show={"Display","จัดแสดง"},
	buy={"Buy","ซื้อ"}, sell={"Sell","ขาย"}, storage={"Storage","คลัง"}, best={"Best Show","โชว์ตัวท็อป"},
	slot={"Plinth","แท่น"}, slots={"Plinths","แท่นโชว์"}, active={"Equipped","สวมอยู่"}, owned={"Owned","มีแล้ว"},
	claw={"Claws","กรงเล็บ"}, clock={"Clocks","นาฬิกา"}, choose={"Choose a plinth","เลือกแท่นจัดแสดง"},
	take={"Store","เก็บ"}, cancel={"Cancel","ยกเลิก"}, sellCheck={"Sell for","ขายในราคา"}, empty={"Empty","ว่าง"},
	sellInfo={"Selling pays 60 seconds of base income.","ขายได้เท่ารายได้พื้นฐาน 60 วินาที"},
	moreCash={"You need more cash","เงินยังไม่พอ"}, inOrder={"Buy the previous tier first","ซื้อขั้นก่อนหน้าก่อน"},
	missing={"Check your museum selection","ตรวจสอบตัวที่เลือก"}, placed={"Museum updated","อัปเดตพิพิธภัณฑ์แล้ว"},
	bestDone={"Top earners on display","จัดแสดงตัวทำเงินสูงสุดแล้ว"}, bought={"Upgrade complete!","อัปเกรดแล้ว!"},
	full={"Museum full! Sell a stored creature.","คลังเต็ม! ขายตัวที่เก็บไว้ก่อน"}, sold={"Sold","ขายแล้ว"},
	claimed={"Claimed","รับแล้ว"}, notReady={"Complete this quest and display a creature","ทำภารกิจและจัดแสดงก่อน"},
	saved={"Progress saved","บันทึกแล้ว"}, saveError={"Reconnecting to your museum…","กำลังเชื่อมต่ออีกครั้ง…"},
	loading={"Opening your museum…","กำลังเปิดพิพิธภัณฑ์…"}, offline={"While you were away","รายได้ระหว่างออฟไลน์"},
	found={"caught","จับได้"}, base={"Base value","ค่าพื้นฐาน"}, claim={"Claim","รับ"},
	today={"Daily quests","ภารกิจรายวัน"}, reset={"Resets in","รีเซ็ตใน"}, reward={"10 minutes of income each","แต่ละภารกิจให้รายได้ 10 นาที"},
	perfect={"First PERFECT bonus","โบนัสสุดยอดครั้งแรก"}, settings={"Settings","ตั้งค่า"},
	sound={"Sound effects","เสียงเอฟเฟกต์"}, language={"Language","ภาษา"}, reduced={"Reduce motion","ลดการเคลื่อนไหว"},
	on={"On","เปิด"}, off={"Off","ปิด"}, unlockAuto={"Auto unlocks at 20 drops","อัตโนมัติปลดล็อกเมื่อหย่อน 20 ครั้ง"},
	toStorage={"In storage  •  Use Best Show in Museum","เก็บเข้าคลังแล้ว  •  กดโชว์ตัวท็อปในพิพิธภัณฑ์"},
	noStored={"New catches go here once your plinths fill.","เมื่อแท่นเต็ม ตัวใหม่จะถูกเก็บที่นี่"},
	chance={"Per shadow","ต่อหนึ่งเงา"}, rarity={"Rarity","ระดับ"}, size={"Size","ขนาด"}, mutation={"Mutation","ลักษณะพิเศษ"},
	compare={"Reveal rarity uses base luck ×1.","ค่าบนหน้าผลจับใช้โชคพื้นฐาน ×1"},
	set={"Full set: +10% income","ครบชุด: รายได้ +10%"}, progress={"Discovered","ค้นพบแล้ว"},
	discover={"Find in","ค้นหาใน"}, equip={"Current tier","ระดับปัจจุบัน"}, perTurn={"XP / turn","XP / รอบ"},
	earned={"Museum income","รายได้พิพิธภัณฑ์"}, bonus={"Set bonus","โบนัสชุด"}, tap={"Tap","แตะ"},
	again={"Try again","ลองอีกครั้ง"}, rescueInfo={"Missed? The claw saves a catch.","พลาดก็ยังได้ตัวสำรอง"},
	tier={"Tier","ขั้น"}, all={"All eras open","เปิดครบทุกยุค"}, controls={"E · Drop or grab    /    M · Museum","E · หย่อนหรือจับ    /    M · พิพิธภัณฑ์"},
	dropHere={"Drop here once","หย่อนที่นี่ 1 ครั้ง"}, gate={"Needs Wind Power","ต้องใช้พลังไขลาน"},
	newClaw={"Upgrade your claw","อัปเกรดกรงเล็บ"}, 
	tenMin={"10 min","10 นาที"}, sealed={"Molten Earth  •  Coming soon","ยุคโลกลาวา  •  เร็ว ๆ นี้"},
	beforeDrop={"Assumes a Great tap","คำนวณจากการกดระดับเยี่ยม"},
	noDisplay={"Catch a creature to start your collection.","จับตัวแรกเพื่อเริ่มสะสม"},
	room={"Guest museum","พิพิธภัณฑ์แขก"}, locked={"Locked","ยังล็อกอยู่"}, drops={"Drops","หย่อนแล้ว"},
}
function T.get(key:string,th:boolean):string
	local pair=strings[key]
	if not pair then return key end
	return pair[if th then 2 else 1]
end
function T.label(row:any,th:boolean):string return if th then row.th else row.name end
function T.name(id:number,th:boolean):string
	return (if th then C.SpeciesTH else C.Species)[math.ceil(id/8)][(id-1)%8+1]
end
function T.time(t:number):string
	local seconds=math.max(0,math.ceil(t))
	if seconds>=3600 then return string.format("%d:%02d:%02d",math.floor(seconds/3600),math.floor(seconds/60)%60,seconds%60) end
	return string.format("%d:%02d",math.floor(seconds/60),seconds%60)
end
return T
