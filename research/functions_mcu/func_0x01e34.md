# func_0x01e34

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080001e34) | `0x00001e34` |
| code size | 30 B |
| region | code A |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x01e4a (b, outside function list)

## Callers (callers / xrefs)

- `func_0x054dc` (bl @0x00005590)
- `func_0x056bc` (bl @0x0000574e)


## Disassembly

```asm
  01e34:  push {r4, lr}                     
  01e36:  mov r2, r0                        
  01e38:  mov r3, r1                        
  01e3a:  movs r1, #0                       
  01e3c:  movs r4, #0                       
  01e3e:  nop                               
  01e40:  b #0x1e4a                         -> 0x01e4a (outside function list)
  01e42:  ldrb r0, [r2, r1]                 
  01e44:  add r0, r4                        
  01e46:  uxtb r4, r0                       
  01e48:  adds r1, r1, #1                   
  01e4a:  cmp r1, r3                        
  01e4c:  blt #0x1e42                       
  01e4e:  uxtb r0, r4                       
  01e50:  pop {r4, pc}                      
```
