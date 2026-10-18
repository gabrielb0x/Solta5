# func_0x11cac

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080011cac) | `0x00011cac` |
| code size | 8 B |
| region | code D (0x11894 tbb machine, 0x11cb4 OTA-init) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- `func_0x04c14` (0x00004c14, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  11cac:  push {r4, lr}                     
  11cae:  bl #0x4c14                        -> func_0x04c14
  11cb2:  pop {r4, pc}                      
```
