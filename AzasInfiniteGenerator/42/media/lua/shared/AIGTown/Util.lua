local U={}
-- Products stay below 2^53; do not depend on the game's global random stream.
function U.hash(seed,x,y,salt)
 local n=(seed+(x or 0)*7381+(y or 0)*19391+(salt or 0)*104729)%2147483647
 return (n*48271)%2147483647
end
function U.rng(seed)
 local r={state=seed%2147483646+1}
 function r:int(lo,hi)
  assert(hi>=lo,'Invalid random interval')
  self.state=(self.state*48271)%2147483647
  return lo+self.state%(hi-lo+1)
 end
 function r:pick(a) assert(#a>0,'Empty material palette');return a[self:int(1,#a)] end
 function r:chance(n) return self:int(0,99)<n end
 function r:shuffle(a) for i=#a,2,-1 do local j=self:int(1,i);a[i],a[j]=a[j],a[i] end;return a end
 return r
end
function U.copy(t) local a={};for k,v in pairs(t) do a[k]=type(v)=='table' and U.copy(v) or v end;return a end
function U.key(x,y,z) return x..'_'..y..'_'..(z or 0) end
function U.chunk(x,y) return math.floor(x/8)..'_'..math.floor(y/8) end
function U.rect(x,y,w,h) return {x=x,y=y,w=w,h=h} end
function U.has(stack,props,flag) for _,s in ipairs(stack or {}) do if props[s] and props[s][flag] then return true end end;return false end
function U.pause() if coroutine.running() then coroutine.yield() end end
return U
