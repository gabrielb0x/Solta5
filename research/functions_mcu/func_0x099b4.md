# func_0x099b4

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800099b4) | `0x000099b4` |
| code size | 8 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  099b4:  mov r1, r0                        
  099b6:  ldrh r0, [r1, #0x10]              
  099b8:  uxtb r0, r0                       
  099ba:  bx lr                             
```
