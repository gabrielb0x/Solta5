# func_0x04f50

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080004f50) | `0x00004f50` |
| code size | 8 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- `func_0x12b50` (bl @0x00012b80)
- `func_0x12d90` (bl @0x00012dc0)


## Disassembly

```asm
  04f50:  mov r1, r0                        
  04f52:  ldr r0, [r1, #4]                  
  04f54:  uxth r0, r0                       
  04f56:  bx lr                             
```
