# func_0x119c4

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800119c4) | `0x000119c4` |
| code size | 32 B |
| region | code D (0x11894 tbb machine, 0x11cb4 OTA-init) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x149a4 (bl, outside function list)
- 0x14a54 (bl, outside function list)
- 0x14b2c (bl, outside function list)
- 0x14bec (bl, outside function list)
- 0x14cac (bl, outside function list)
- 0x14d58 (bl, outside function list)
- 0x14df8 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  119c4:  push {r4, lr}                     
  119c6:  bl #0x14a54                       -> 0x14a54 (outside function list)
  119ca:  bl #0x14df8                       -> 0x14df8 (outside function list)
  119ce:  bl #0x14b2c                       -> 0x14b2c (outside function list)
  119d2:  bl #0x14bec                       -> 0x14bec (outside function list)
  119d6:  bl #0x14cac                       -> 0x14cac (outside function list)
  119da:  bl #0x14d58                       -> 0x14d58 (outside function list)
  119de:  bl #0x149a4                       -> 0x149a4 (outside function list)
  119e2:  pop {r4, pc}                      
```
