import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../ember_quest.dart';
import '../objects/ground_block.dart';
import '../objects/platform_block.dart';
import 'water_enemy.dart';

class Fireball extends PositionComponent
    with CollisionCallbacks, HasGameReference<EmberQuestGame> {
  static const double speed = 450;

  //1 means right and -1 means left.
  final int direction;

  final Paint _outer = Paint()..color = const Color(0xFFFF7A00);
  final Paint _core = Paint()..color = const Color(0xFFFFE066);

  Fireball({
    required Vector2 position,
    required this.direction,
  }) : super(position: position, size: Vector2.all(20), anchor: Anchor.center); //end of constructor

  @override
  void onLoad() {
    add(CircleHitbox());
  }//end of onLoad

  @override
  void update(double dt) {
    //Move the fireball across the screen.
    position.x += direction * speed * dt;
    super.update(dt);

    //Remove the fireball once it is off screen or the game is over.
    if (position.x > game.size.x + size.x ||
        position.x < -size.x ||
        game.health <= 0) {
      removeFromParent();
    }//end of if
  }//end of update

  @override
  void render(Canvas canvas) {
    //Draw an orange ball with a yellow center.
    final c = Offset(size.x / 2, size.y / 2);
    canvas.drawCircle(c, size.x / 2, _outer);
    canvas.drawCircle(c, size.x / 4, _core);
  }//end of render

  @override
  void onCollisionStart(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);
    //Pop the water enemy and give a point for the kill.
    if (other is WaterEnemy) {
      if (!other.isPopped) {
        other.pop();
        game.starsCollected++;
        removeFromParent();
      }//end of inner if
    }//end of if
    //Fireballs stop when they hit a block.
    else if (other is GroundBlock || other is PlatformBlock) {
      removeFromParent();
    }//end of else if
  }//end of onCollisionStart
}//end of Fireball