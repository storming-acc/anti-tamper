do
    local executed = false

    local function DTC_StatsRealityCheck()
        if executed then return end
        executed = true

        local ok, passed = pcall(function()
            local Stats = game:GetService("Stats")

            local total = Stats:GetTotalMemoryUsageMb()
            local instanceMemory = Stats:GetMemoryUsageMbForTag(
                Enum.DeveloperMemoryTag.Instance
            )

            if typeof(total) ~= "number"
                or typeof(instanceMemory) ~= "number"
            then
                return false
            end

            if total ~= total or instanceMemory ~= instanceMemory then
                return false
            end

            if total == math.huge or total == -math.huge
                or instanceMemory == math.huge
                or instanceMemory == -math.huge
            then
                return false
            end

            if total <= 0 or instanceMemory < 0 then
                return false
            end

            return true
        end)

        print(if ok and passed then "PASS" else "DTC")
    end

    DTC_StatsRealityCheck()
end