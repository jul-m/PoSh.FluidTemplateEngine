BeforeAll {
    if (-not (Get-Command Initialize-TestEnvironment -ErrorAction SilentlyContinue)) {
        . "$PSScriptRoot/_pwsh.tests.tools.ps1"
    }
    Initialize-TestEnvironment -SkipIfInitialized

    Add-Type -TypeDefinition @'
public class FluidAccessBase { public string Inherited { get; set; } = "inherited"; }
public class FluidAccessProbe : FluidAccessBase {
    public string Name { get; set; } = "probe";
    public string Secret { get; set; } = "s3cr3t";
    public string Field = "field";
    public static string Shared { get; set; } = "static";
}
'@

    function Format-Probe([string]$Source) {
        Format-LiquidString -Source $Source -Model @{ p = [FluidAccessProbe]::new() }
    }
}

Describe 'Member access allow-list' {
    BeforeEach {
        Set-FluidModuleConfig -Reset
    }

    It 'Hides every member of an unregistered type' {
        Format-Probe '[{{ p.Name }}{{ p.Secret }}{{ p.Field }}{{ p["Secret"] }}]' | Should -BeExactly '[]'
    }

    It 'Does not disclose an unregistered type through the json filter' {
        Format-Probe '{{ p | json }}' | Should -Not -Match 's3cr3t'
    }

    It 'Exposes inherited and own instance members of a registered type, but no static one' {
        Register-FluidType -Type ([FluidAccessProbe])
        Format-Probe '{{ p.Name }},{{ p.Inherited }},{{ p.Field }},[{{ p.Shared }}]' |
            Should -BeExactly 'probe,inherited,field,[]'
    }

    It 'Exposes only the listed members' {
        Register-FluidType -Type ([FluidAccessProbe]) -Member Name
        Format-Probe '{{ p.Name }}[{{ p.Secret }}]' | Should -BeExactly 'probe[]'
    }

    It 'Applies a base type registration to a derived type' {
        Register-FluidType -Type ([FluidAccessBase])
        Format-Probe '{{ p.Inherited }}[{{ p.Name }}]' | Should -BeExactly 'inherited[]'
    }

    It 'Matches member names with the configured casing' {
        Register-FluidType -Type ([FluidAccessProbe])
        Format-Probe '[{{ p.name }}]{{ p.Name }}' | Should -BeExactly '[]probe'
        Set-FluidModuleConfig -IgnoreMemberCasing:$true
        Format-Probe '[{{ p.name }}]' | Should -BeExactly '[probe]'
    }
}
