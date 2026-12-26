--!strict
-- Authoring data for this place. All catches are free. No purchased currency or boosts.
local C = {}
C.Version = 1
C.Seats = 6
C.Storage = 100
C.AutoAfter = 20
C.StartPower = 10
C.PowerStep = 5
C.StartPlinths = 6
C.MaxLevel = 48
C.NextGate = 250
C.NextYears = 4500000000
C.StormPeriod = 1800
C.StormLength = 300
C.OfflineCap = 8 * 3600
C.WindRadius = 5.2
C.GearInterval = 8
C.GearDuration = 3
C.MeterPeriod = 1.2
C.MeterLimit = 12
C.Fall = 4
C.GrabTime = 6
C.Reveal = 6
C.StartLuck = 8
C.Eras = {
	{name="Arcade Age", th="ยุคอาร์เคด", gate=10, years=10, base=2, color="25ebdf"},
	{name="Castle Age", th="ยุคปราสาท", gate=40, years=500, base=25, color="90bdff"},
	{name="Pyramid Age", th="ยุคพีระมิด", gate=80, years=2000, base=300, color="ffd267"},
	{name="Ice Age", th="ยุคน้ำแข็ง", gate=130, years=10000, base=4000, color="9afff1"},
	{name="Dino Age", th="ยุคไดโนเสาร์", gate=180, years=66000000, base=60000, color="b1f347"},
}
C.Species = {
	{"Joystick Crab","Cassette Worm","Floppy Bat","Boombox Bulldog","Pixel Fox","Neon Gecko","Disco Peacock","High Score Dragon"},
	{"Torch Moth","Bucket Frog","Shield Tortoise","Jester Goat","Armored Boar","Stained Glass Owl","Royal Griffin","Crown Wyvern"},
	{"Sand Scarab","Clay Cat","Bandage Bunny","Oasis Camel","Gilded Cobra","Sphinx Cub","Falcon Guardian","Sun Jackal"},
	{"Snow Lemming","Frost Hare","Woolly Calf","Tusk Seal","Cave Bear","Sabertooth","Crystal Mammoth","Aurora Elk"},
	{"Fern Hatchling","Pebble Raptor","Dome Head","Spike Tail","Three-Horn","Sky Wing","Tyrant King","Volcano Titan"},
}
C.SpeciesTH = {
	{"ปูจอยสติ๊ก","หนอนเทป","ค้างคาวฟลอปปี้","บูลด็อกวิทยุ","จิ้งจอกพิกเซล","จิ้งจกนีออน","นกยูงดิสโก้","มังกรไฮสกอร์"},
	{"ผีเสื้อคบเพลิง","กบหมวกถัง","เต่าโล่","แพะตัวตลก","หมูป่าเกราะ","ฮูกกระจกสี","กริฟฟินหลวง","ไวเวิร์นมงกุฎ"},
	{"ด้วงทราย","แมวดินเผา","กระต่ายพันผ้า","อูฐโอเอซิส","งูเห่าทอง","ลูกสฟิงซ์","เหยี่ยวพิทักษ์","หมาในสุริยะ"},
	{"เลมมิงหิมะ","กระต่ายน้ำค้าง","ลูกวัวขนฟู","แมวน้ำเขี้ยวยาว","หมีถ้ำ","เสือเขี้ยวดาบ","แมมมอธผลึก","กวางแสงเหนือ"},
	{"ลูกไดโนเฟิร์น","แรปเตอร์หิน","ไดโนหัวโดม","ไดโนหางหนาม","สามเขา","ปีกเวหา","ราชานักล่า","ไททันภูเขาไฟ"},
}
C.Rarity = {
	{name="Common", th="ธรรมดา", base=1, income=1, window=.62, color="edf4ff"},
	{name="Uncommon", th="ไม่ธรรมดา", base=3.5, income=2, window=.57, color="71f59c"},
	{name="Rare", th="หายาก", base=8, income=5, window=.50, color="4bc7ff"},
	{name="Epic", th="อีปิก", base=22, income=14, window=.44, color="d68aff"},
	{name="Legendary", th="ตำนาน", base=80, income=45, window=.38, color="ffcf42"},
	{name="Mythic", th="เทพนิยาย", base=500, income=200, window=.34, color="ff5477"},
}
C.Ranks = {1,1,2,2,3,4,5,6}
C.Sizes = {
	{name="Normal",th="ปกติ",chance=.7549,income=1,scale=1},
	{name="Big",th="ใหญ่",chance=.1887,income=1.5,scale=1.12},
	{name="Giant",th="ยักษ์",chance=.0497,income=2.5,scale=1.27},
	{name="Colossal",th="มหึมา",chance=.0067,income=6,scale=1.46},
}
C.Mutations = {
	{name="Classic",th="ดั้งเดิม",chance=.9039,income=1,color="f3faff"},
	{name="Gold",th="ทอง",chance=.0646,income=2,color="ffc544"},
	{name="Fossil",th="ฟอสซิล",chance=.0248,income=3.5,color="ffda99"},
	{name="Glitch",th="กลิตช์",chance=.0067,income=7,color="64faff"},
	{name="Paradox",th="พาราด็อกซ์",chance=.01,income=12,color="ff7bf4"},
}
C.Clocks = {
	{name="Wooden Key",th="กุญแจไม้",price=0,xp=10,color="ed9561"},
	{name="Brass Clock",th="นาฬิกาทองเหลือง",price=60,xp=30,color="ffc553"},
	{name="Cuckoo Clock",th="นาฬิกานกกุ๊กกู๋",price=6000,xp=90,color="fe795c"},
	{name="Water Clock",th="นาฬิกาน้ำ",price=120000,xp=270,color="4df5ef"},
	{name="Clock Tower",th="หอนาฬิกา",price=2000000,xp=800,color="7aafff"},
	{name="Steam Engine",th="เครื่องจักรไอน้ำ",price=25000000,xp=2500,color="ff9051"},
	{name="Moon Clock",th="นาฬิกาจันทรา",price=300000000,xp=6500,color="ad8aff"},
	{name="Star Clock",th="นาฬิกาดารา",price=3000000000,xp=14000,color="fff19b"},
}
C.Claws = {
	{name="Rusty Claw",th="กรงเล็บสนิม",price=0,luck=1,color="ff794f"},
	{name="Steel Claw",th="กรงเล็บเหล็ก",price=250,luck=1.5,color="a6ccea"},
	{name="Hydraulic Claw",th="กรงเล็บไฮดรอลิก",price=15000,luck=2,color="ffd13a"},
	{name="Magnet Claw",th="กรงเล็บแม่เหล็ก",price=400000,luck=3,color="ff4267"},
	{name="Laser Claw",th="กรงเล็บเลเซอร์",price=10000000,luck=4.5,color="17e2d7"},
	{name="Quantum Claw",th="กรงเล็บควอนตัม",price=250000000,luck=7,color="ac70ff"},
	{name="Infinity Claw",th="กรงเล็บอนันต์",price=6000000000,luck=10,color="fff283"},
}
C.PlinthCost = {3000,60000,1000000,15000000,120000000,1000000000}
C.Grades = {
	{name="PERFECT",th="สุดยอด",at=.92,power=1,luck=1.25,color="ffdd49"},
	{name="Great",th="เยี่ยม",at=.75,power=.97,luck=1,color="69fba3"},
	{name="Good",th="ดี",at=.45,power=.93,luck=1,color="41cfff"},
	{name="Weak",th="ลองอีกครั้ง",at=0,power=.85,luck=1,color="b18df9"},
}
C.Missions = {
	{name="Land 3 PERFECT drops",th="กดได้สุดยอด 3 ครั้ง",goal=3},
	{name="Catch an Epic or better",th="จับระดับอีปิกขึ้นไป",goal=1},
	{name="Wind for 45 seconds",th="ไขลาน 45 วินาที",goal=45},
	{name="Catch 8 creatures",th="จับสิ่งมีชีวิต 8 ตัว",goal=8},
	{name="Tap 4 golden gears",th="แตะเฟืองทอง 4 ครั้ง",goal=4},
	{name="Grab 4 shadows on target",th="จับเงาตรงเป้า 4 ครั้ง",goal=4},
}
return C
