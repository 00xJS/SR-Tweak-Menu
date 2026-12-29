-- Lin, or Johnny once the list is his, comes along to steal the car (inner_theft.lua). One line for each level of trust.
-- start: getting going. road: on the way back. hot: somebody is after the car. bye: 1 goes home alone, 2 and 3 ask for a
-- ride back to the church, 4 stays. home: at the church again.
return {
Lin={
 start={"I'm coming with you. Somebody has to look out for that car.","Change of plans. I'm coming. You drive, I'll judge.",
  "I'm coming along. I've been stuck in here all day.","Wait up, I'm coming. I miss doing this with you."},
 road={"Hear that engine? Don't ruin it.","You take corners like my aunt. Faster.",
  "See? This beats a party. Nobody's talking.","When I open my own shop, you're my first hire. You'd be terrible. I don't care."},
 hot={"They're on us. Don't you dare scratch it.","We've got company. Lose them.","Here they come. Okay, now you can floor it.","This is my favorite part. Drive!"},
 done={"Not a scratch. Okay, I'm a little impressed.","Clean. I'd have been faster, but clean.","That was perfect. I'm not saying it twice.","Look at that car. Look at us. We're good at this."},
 hurt={"I was sitting right there when you hit that. Half pay.","I felt that dent in my teeth. Half pay.","We hit one thing. One. Half pay.","I'll swear the dent was already there. You still only get half."},
 wrecked={"Well. It was a nice car.","Next time, I'm driving.","Are you okay? Good. Now look at my car.","We're alive. The car isn't. I'll take it."},
 bye={"I'll walk from here. See you around.","Give me a ride back to the church?","Drop me at the church? I don't feel like walking.","I've got nowhere to be. Where are we going?"},
 home={nil,"Thanks for the ride.","That was fun. Don't tell Johnny."}},
Gat={
 start={"I'm riding with you. She'd want somebody picky there.","I'm coming. It's her list. Least I can do is show up.",
  "Hold up, I'm coming. I don't wanna do her list from a chair.","I'm coming with you. She always said we'd be good at this."},
 road={"She'd be yelling at you about third gear right now.","You drive like she taught you. That's a compliment.",
  "There's a note next to this one. 'Don't let Johnny drive.'","I keep waiting for her to call and tell me we're doing it wrong."},
 hot={"Somebody wants it back. Tough.","Go, go! I'll worry about them.","Finally, some traffic. Floor it!","Just like old times. Don't stop for anything."},
 done={"Not a scratch. She'd have found one.","One more off the list. Nice driving.","That's another one for her. Thanks.","She'd be proud of you. She'd never say it, so I will."},
 hurt={"Half pay. She'd have made it a quarter.","That dent's gonna haunt me. Half pay.","If anybody asks, it was a pole. Half pay.","I can't talk. I opened a door into a pole once. Half pay."},
 wrecked={"Okay. That one's not getting crossed off.","So that wasn't the plan. Kinda pretty, though.","You good? Good. She's laughing at both of us.","We walked away. That's the only part I care about."},
 bye={"I'm gonna walk a while. Go on.","Can you run me back to the church?","Take me back to the church? I wanna cross it off.","I don't feel like going back yet. Where to?"},
 home={nil,"This is good. Thanks.","Thanks for coming. She'd say it, too."}}
}
