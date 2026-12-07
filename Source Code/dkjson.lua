--
-- dkjson.lua - JSON module for Lua
-- Version 2.5
-- Source: https://github.com/LuaDist/dkjson
--

local json = { version = "dkjson 2.5" }

local math_type = math.type or function(n)
    if type(n) ~= "number" then return nil end
    if n % 1 == 0 then return "integer" else return "float" end
end

local function escape_str(s)
    local replacements = {
        ['"']  = '\\"',
        ['\\'] = '\\\\',
        ['\b'] = '\\b',
        ['\f'] = '\\f',
        ['\n'] = '\\n',
        ['\r'] = '\\r',
        ['\t'] = '\\t'
    }
    return s:gsub('[%z\1-\31\\"]', replacements)
end

function json.encode(value)
    local t = type(value)

    if t == "nil" then
        return "null"

    elseif t == "number" then
        if value ~= value or value == math.huge or value == -math.huge then
            return "null"
        end
        return tostring(value)

    elseif t == "boolean" then
        return value and "true" or "false"

    elseif t == "string" then
        return '"' .. escape_str(value) .. '"'

    elseif t == "table" then
        local isArray = true
        local max = 0

        for k, v in pairs(value) do
            if type(k) ~= "number" then
                isArray = false
                break
            elseif k > max then
                max = k
            end
        end

        local items = {}

        if isArray then
            for i = 1, max do
                table.insert(items, json.encode(value[i]))
            end
            return "[" .. table.concat(items, ",") .. "]"
        else
            for k, v in pairs(value) do
                table.insert(items, json.encode(k) .. ":" .. json.encode(v))
            end
            return "{" .. table.concat(items, ",") .. "}"
        end
    end

    error("JSON encode: unsupported type " .. t)
end

-- JSON DECODER
function json.decode(str)
    local pos = 1

    local function skip()
        local _, e = str:find("^[ \n\r\t]+", pos)
        if e then pos = e + 1 end
    end

    local function parse_value()
        skip()

        local c = str:sub(pos, pos)

        -- null
        if str:sub(pos, pos+3) == "null" then
            pos = pos + 4
            return nil
        end

        -- true
        if str:sub(pos, pos+3) == "true" then
            pos = pos + 4
            return true
        end

        -- false
        if str:sub(pos, pos+4) == "false" then
            pos = pos + 5
            return false
        end

        -- number
        local num = str:match("^%-?%d+%.?%d*[eE]?[%+%-]?%d*", pos)
        if num and #num > 0 then
            pos = pos + #num
            return tonumber(num)
        end

        -- string
        if c == '"' then
            local i = pos + 1
            local res = ""

            while i <= #str do
                local ch = str:sub(i, i)

                if ch == '"' then
                    pos = i + 1
                    return res
                elseif ch == "\\" then
                    local esc = str:sub(i+1, i+1)
                    local map = {
                        ['"'] = '"',
                        ['\\'] = '\\',
                        ['/'] = '/',
                        ['b'] = '\b',
                        ['f'] = '\f',
                        ['n'] = '\n',
                        ['r'] = '\r',
                        ['t'] = '\t'
                    }
                    res = res .. (map[esc] or esc)
                    i = i + 2
                else
                    res = res .. ch
                    i = i + 1
                end
            end

            error("JSON decode: unterminated string")
        end

        -- array
        if c == "[" then
            pos = pos + 1
            local arr = {}
            skip()

            if str:sub(pos, pos) == "]" then
                pos = pos + 1
                return arr
            end

            while true do
                table.insert(arr, parse_value())
                skip()

                local ch = str:sub(pos, pos)
                if ch == "]" then
                    pos = pos + 1
                    break
                elseif ch ~= "," then
                    error("JSON decode: expected ',' or ']'")
                end

                pos = pos + 1
            end

            return arr
        end

        -- object
        if c == "{" then
            pos = pos + 1
            local obj = {}
            skip()

            if str:sub(pos, pos) == "}" then
                pos = pos + 1
                return obj
            end

            while true do
                skip()
                local key = parse_value()
                skip()

                if str:sub(pos, pos) ~= ":" then
                    error("JSON decode: expected ':'")
                end

                pos = pos + 1
                obj[key] = parse_value()
                skip()

                local ch = str:sub(pos, pos)
                if ch == "}" then
                    pos = pos + 1
                    break
                elseif ch ~= "," then
                    error("JSON decode: expected ',' or '}'")
                end

                pos = pos + 1
            end

            return obj
        end

        error("JSON decode: unexpected character '" .. c .. "' at position " .. pos)
    end

    return parse_value()
end

return json
