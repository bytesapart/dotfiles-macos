-- One argument for a shell command, whatever is in it: names of networks and
-- devices come from outside and may contain quotes or $(commands)
return function(text)
  return "'" .. tostring(text):gsub("'", "'\\''") .. "'"
end
