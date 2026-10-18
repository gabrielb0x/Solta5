# func_0x178c4

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800178c4) | `0x000178c4` |
| code size | 12 B |
| region | code G |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x17370 (b, outside function list)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  178c4:  push {r1, r3, r5, r6, r7, lr}     
  178c6:  adr r5, #0x32c                    
  178c8:  str r5, [sp, #0x2a0]              
  178ca:  strh r1, [r1, #0x2c]              
  178cc:  .byte 0x6e, 0xf5                  
  178ce:  b #0x17370                        -> 0x17370 (outside function list)
```
