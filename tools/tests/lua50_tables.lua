-- Lua 5.0 table-library size semantics on the Lua 5.1 CI interpreter.
-- table.insert/remove maintain a remembered size (table.setn). Merely
-- clearing numeric entries does NOT clear that size. See Lua 5.0 manual §5.4.
-- This models the table behavior, not the entire Azeroth Survivors runtime.
local sizes = setmetatable({}, {__mode="k"})
local nativeSort, nativeConcat = table.sort, table.concat
function table.getn(t)
 local n = rawget(t, "n")
 if type(n) == "number" and n >= 0 then return n end
 n = sizes[t]
 if n ~= nil then return n end
 n = 0
 while rawget(t,n+1) ~= nil do n=n+1 end
 return n
end
function table.setn(t,n)
 if type(rawget(t,"n"))=="number" then rawset(t,"n",n) else sizes[t]=n end
end
function table.insert(t,...)
 local n=table.getn(t)
 local count=select("#",...)
 local pos,value
 if count==1 then pos,value=n+1,... else pos,value=... end
 assert(count==1 or count==2,"bad table.insert arity")
 for i=n,pos,-1 do t[i+1]=t[i] end
 t[pos]=value
 table.setn(t,math.max(n+1,pos))
end
function table.remove(t,pos)
 local n=table.getn(t)
 pos=pos or n
 if pos<1 or pos>n then return end
 local value=t[pos]
 for i=pos,n-1 do t[i]=t[i+1] end
 t[n]=nil
 table.setn(t,n-1)
 return value
end
function table.sort(t,cmp)
 local n=table.getn(t)
 local tmp={}
 for i=1,n do
  assert(t[i]~=nil,"Lua 5.0 list size includes a nil entry at index "..i)
  tmp[i]=t[i]
 end
 nativeSort(tmp,cmp)
 for i=1,n do t[i]=tmp[i] end
end
function table.concat(t,sep,i,j)
 return nativeConcat(t,sep,i or 1,j or table.getn(t))
end
-- Keep the fixture honest: deletion does not affect the remembered size.
local check={}
table.insert(check,1)
check[1]=nil
assert(table.getn(check)==1)
table.remove(check)
assert(table.getn(check)==0)
