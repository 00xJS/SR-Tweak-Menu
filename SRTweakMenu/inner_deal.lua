-- Money is in cents. Loan principal belongs to the campaign snapshot.
local D={floor=120000,percent=30}
function D.advance(d,cash)
 if d.linAdvance or d.linDebt or d.rimPaid or cash<0 or cash>=D.floor then return 0 end
 d.linDebt=D.floor-cash
 d.linAdvance=true
 return d.linDebt
end
function D.pay(d,cash)
 local debt=math.tointeger(d.linDebt or 0)
 if not debt or debt<=0 or debt>D.floor or cash<=0 or cash>0x7fffffff then return 0 end
 local amount=math.min(debt,cash)
 d.linDebt=debt-amount
 return amount
end
function D.money(cents) return string.format("$%d.%02d",cents//100,cents%100) end
return D
