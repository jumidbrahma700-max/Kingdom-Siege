extends Control
## Lightweight animated chapter ambience, in reference title-card coordinates.
var chapter:int=2
var elapsed:float=0.0
func _process(delta:float)->void:
	elapsed+=delta
	queue_redraw()
func _draw()->void:
	var s:=size
	if s.x<=0 or s.y<=0:return
	var palette:={
		2:Color("d9ba77"),3:Color("e59a51"),4:Color("72cbd7"),5:Color("cbdde8"),
		6:Color("ef7540"),7:Color("a9b8d4"),8:Color("d0a569"),9:Color("e56b58"),10:Color("f3d694")}
	var tint:Color=palette.get(chapter,Color.WHITE)
	var count:int=40 if chapter in [5,6,9] else 27
	for i in range(count):
		var seed:=float(i)*1.61803399
		var x0:=fposmod(sin(seed*12.9898)*43758.5453,1.0)
		var y0:=fposmod(sin(seed*78.233+2.1)*19729.318,1.0)
		var speed:=0.013+fposmod(seed,0.016)
		var x:=x0
		var y:=y0
		var opacity:=0.26+0.33*(0.5+0.5*sin(elapsed*(0.6+fposmod(seed,1.2))+seed))
		match chapter:
			2: # warm dust, gently ascending from farms
				y=fposmod(y0-elapsed*speed*0.6,1.0)
				x=fposmod(x0+sin(elapsed*0.35+seed)*0.012,1.0)
			3: # torch sparks
				y=fposmod(y0-elapsed*speed*1.7,1.0)
				x=fposmod(x0+elapsed*0.008+sin(elapsed*1.5+seed)*0.012,1.0)
			4: # drifting forest fireflies
				x=fposmod(x0+sin(elapsed*0.65+seed)*0.035,1.0)
				y=fposmod(y0+cos(elapsed*0.55+seed)*0.028,1.0)
			5: # mountain snow
				y=fposmod(y0+elapsed*speed*1.8,1.0)
				x=fposmod(x0+elapsed*0.014+sin(seed+elapsed)*0.008,1.0)
			6: # volcanic ember trails
				y=fposmod(y0-elapsed*speed*3.0,1.0)
				x=fposmod(x0+elapsed*0.022,1.0)
			7: # drifting cold mist and scattered ash
				x=fposmod(x0+elapsed*0.018,1.0)
				y=y0+sin(seed+elapsed*0.4)*0.009
			8: # tiny lantern dust illuminated near archive edges
				y=fposmod(y0-elapsed*speed*0.35,1.0)
				x=x0+sin(elapsed*0.3+seed)*0.008
				opacity*=0.7
			9: # diagonal red siege ash
				y=fposmod(y0-elapsed*speed*2.2,1.0)
				x=fposmod(x0+elapsed*0.038,1.0)
			10: # golden celebratory drifting glints
				y=fposmod(y0-elapsed*speed,1.0)
				x=fposmod(x0+sin(elapsed*0.5+seed)*0.024,1.0)
		var p:=Vector2(x*s.x,y*s.y)
		var r:float=(1.2+fposmod(seed,1.8))*s.y/720.0
		var color:=Color(tint,opacity)
		if chapter==4 or chapter==8:
			draw_circle(p,r*3.0,Color(tint,opacity*0.10),true,-1,true)
		if chapter in [6,9]:
			draw_line(p-Vector2(6,-9)*s.y/720.0,p,color,1.3,true)
		elif chapter==10:
			draw_line(p-Vector2(r*2.0,0),p+Vector2(r*2.0,0),color,1,true)
			draw_line(p-Vector2(0,r*2.0),p+Vector2(0,r*2.0),color,1,true)
		else:draw_circle(p,r,color,true,-1,true)
	if chapter==7:
		for i in range(3):
			var y:float=s.y*(0.63+0.10*i)+sin(elapsed*0.4+i)*9
			draw_rect(Rect2(0,y,s.x,8.0),Color(0.68,0.78,0.9,0.025))
	if chapter==8:
		# Soft, slow lantern breathing (no sharp flashes).
		var pulse:=0.025+0.015*sin(elapsed*1.1)
		draw_circle(Vector2(s.x*0.16,s.y*0.76),s.y*0.24,Color(1.0,0.67,0.23,pulse),true,-1,true)
	if chapter==10:
		draw_rect(Rect2(0,s.y*0.68,s.x,s.y*0.32),Color(0.8,0.6,0.24,0.015+elapsed*0.002))
