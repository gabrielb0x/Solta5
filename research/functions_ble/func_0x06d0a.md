# func_0x06d0a

| | |
|---|---|
| offset in file | `0x06d0a` |
| vaddr (base 0x01800000) | `0x01806d0a` |
 | code size | 12 B |
| region | flash driver / OTA code (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x0161917e (bl, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  01806d0a:  push {r4, lr}                     
  01806d0c:  movs r1, #0                       
  01806d0e:  bl #0x161917e                     
  01806d12:  uxth r0, r0                       
  01806d14:  pop {r4, pc}                      
```
