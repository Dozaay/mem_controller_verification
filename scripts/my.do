transcript file assertion_log.txt
run -all;
coverage save coverage.ucdb
coverage report -details -zeros -output missed.txt
coverage report -details -output cov.txt
coverage report -details -html
assertion report -recursive -failed /tb
quit 
