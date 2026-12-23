Set-Location C:\Users\Dienv\ql-experiments\popup_spike
& .\run_s1.ps1 -Target notepad -Trials 30 -Out v_hide.txt -Variant hide -Build
& .\run_s1.ps1 -Target notepad -Trials 30 -Out v_warm.txt -Variant warm
& .\run_s1.ps1 -Target notepad -Trials 30 -Out v_prerender.txt -Variant prerender
'ALLDONE' | Set-Content "$env:TEMP\v_all.txt"
