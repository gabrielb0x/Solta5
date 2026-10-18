# func_0x0c098

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000c098) | `0x0000c098` |
| code size | 24 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- `func_0x04630` (0x00004630, bl)
- `func_0x048f8` (0x000048f8, bl)
- `func_0x05274` (0x00005274, bl)
- `func_0x0c02c` (0x0000c02c, bl)
- `func_0x0d33c` (0x0000d33c, bl)

## Callers (callers / xrefs)

- `func_0x1238c` (bl @0x000123b6)


## Disassembly

```asm
  0c098:  push {r4, lr}                     
  0c09a:  bl #0x4630                        -> func_0x04630
  0c09e:  bl #0xd33c                        -> func_0x0d33c
  0c0a2:  bl #0x5274                        -> func_0x05274
  0c0a6:  bl #0x48f8                        -> func_0x048f8
  0c0aa:  bl #0xc02c                        -> func_0x0c02c
  0c0ae:  pop {r4, pc}                      
```
