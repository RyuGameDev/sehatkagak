extends RefCounted

# A single estimate for word reveal, vowel shape and acting accents. Providers
# supply a waveform and total duration. The voice envelope still controls jaw opening.
var starts=[]
var words=[]
var weight=0.0

func prepare(rows):
	starts.clear()
	words.clear()
	weight=0.0
	for row in rows:
		for word in row.split(" ",false):
			starts.append(weight)
			words.append(word.to_lower())
			weight+=maxi(3,word.length())+1
			if word.right(1) in [".","!","?",","]:weight+=3

func articulate(actor,fraction,delta):
	var k=actor.acting
	var emph=0.0
	var form=0.0
	if actor.speaking and !starts.is_empty():
		var clock=clampf(fraction/.94,0,1)*weight
		var index=maxi(0,starts.bsearch(clock,false)-1)
		var word=words[index]
		var part=clampf((clock-starts[index])/maxi(3,word.length()),0,1)
		var vowel=word[mini(word.length()-1,int(part*word.length()))]
		if vowel in ["o","u","w"]:form=1.0
		elif vowel in ["a","i","e"]:form=-.71
		var punctuation=word.right(1) in ["?","!",",","."]
		if punctuation or word.length()>=6 or index==0:
			emph=sin(PI*part)*(.95 if punctuation else .7)
	var gain=1.0-exp(-delta*8.5)
	k.inflection=lerpf(k.inflection,emph*clampf(k.config.get("intensity",1.0),0,1.2),gain)
	k.rounding=lerpf(k.rounding,form,1.0-exp(-delta*24.0))
