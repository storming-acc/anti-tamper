Environment Logger Test Results
================================

Loggers Tested
--------------

AZT env logger
  Discord : https://discord.gg/Ey3hcXYGpJ
  Versions: v1, v1.2 beta (not used - missing Luau binary), v2

leakD
  Discord : https://discord.gg/QMdKmyUEyB
  Variants: 25ms, Threaded, Cadmio, omni, SL, Aspect


Results
-------

Legend:
  PASS = detection succeeded
  FAIL = detection failed
  ?    = inconclusive / unknown


01_identity.lua
---------------
  AZT v1    PASS
  AZT v2    PASS
  25ms      FAIL
  Threaded  FAIL
  Cadmio    FAIL
  omni      FAIL
  SL        FAIL
  Aspect    FAIL


02_game.lua
-----------
  AZT v1    FAIL
  AZT v2    FAIL
  25ms      FAIL
  Threaded  FAIL
  Cadmio    ?
  omni      FAIL
  SL        FAIL
  Aspect    FAIL


03_job_id.lua
-------------
  AZT v1    PASS
  AZT v2    PASS
  25ms      FAIL
  Threaded  FAIL
  Cadmio    FAIL
  omni      FAIL
  SL        FAIL
  Aspect    FAIL


04_rig.lua
----------
  AZT v1    PASS
  AZT v2    PASS
  25ms      FAIL
  Threaded  FAIL
  Cadmio    FAIL
  omni      FAIL
  SL        ?
  Aspect    FAIL


Notes
-----

- AZT v1.2 beta was not tested - missing Luau binary.